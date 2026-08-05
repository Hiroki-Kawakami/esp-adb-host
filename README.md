# esp-adb-host

`adb` is the single ESP-IDF component for the host side of ADB. Its public
object API owns the connection lifecycle (persisted RSA identity, USB/TCP
transport, reader task) and exposes `Client`, `Stream`, `Shell`, `Sync`,
pairing, and one-shot operations. The wire protocol engine remains
thread-model-agnostic, but is a private module under `src/core/`, not a second
component or public API.

```
esp-adb-host/
  ├── inc/                 public API — Client / Stream / Shell / Sync / pairing
  └── src/core/            private protocol, crypto, identity, transports
```

The component boundary follows the distribution/API boundary, not the internal
threading boundary. Core tests still compile the private sources directly with
`std::thread`; the public layer uses FreeRTOS (`xTaskCreate`) on both targets
(the real kernel on device, pthread-backed compat in the simulator). Only
`inc/` is public. Concrete key, packet, connection, stream-multiplexer, and
transport types stay under `src/core/include/`.

## Transport configuration

The ESP-IDF component exposes an `ADB host > Transport` Kconfig choice:

- `USB only`
- `TCP only`
- `USB + TCP`

Targets with a USB OTG host controller default to `USB + TCP` and may opt out
of either transport. Targets without one, including ESP32, expose only
`TCP only`. The public feature macros `ADB_HAS_USB_TRANSPORT` and
`ADB_HAS_TCP_TRANSPORT` are `1` when the corresponding APIs are available.

Disabled transport implementations are removed from the component's source
list. In particular, a USB-only firmware does not compile the socket, TLS,
pairing, or SPAKE2 sources, while a TCP-only firmware does not compile the USB
host transport or resolve the managed USB component.

## Host identity name

The component persists one RSA host identity and uses it for USB, classic TCP,
and Wireless debugging pairing. Its Android-format public key ends with the
comment `esp-adb-host` by default. An application can set the host name shown by
Android once during startup, before connecting or pairing:

```cpp
adb::set_public_key_comment("my-adb-host");
```

The configured comment is process-wide so every transport and pairing flow uses
the same name. It changes only the public-key comment, not the persisted RSA key
or the TLS certificate subject. A device that has already authorized the key
will not receive the new comment until that authorization is revoked and the
public key is sent again.

## Docs layout

This README is the **front door**: the overview and the cross-cutting rules
every API obeys. Per-surface detail lives in `docs/`, one file per API surface:

| Surface | Detail |
|---|---|
| `Client` — connect + lifecycle, the factory | [`docs/client.md`](docs/client.md) |
| `exec` — one-shot | [`docs/one-shots.md`](docs/one-shots.md) |
| `Shell` — interactive shell session | [`docs/shell.md`](docs/shell.md) |
| `Sync` — filesystem session | [`docs/sync.md`](docs/sync.md) |
| `Stream` — generic raw service stream | [`docs/streams.md`](docs/streams.md) |

When you implement a surface, write its `docs/*.md` **before** the code and link
it here.

## Cross-cutting rules

These hold for **every** API in this component — the per-surface docs reference
them rather than restating them.

### Threading

- **All callbacks fire on the ADB reader thread**, never on the application's UI
  thread. Marshalling to the UI thread is the **application's** responsibility.
  The library never touches any UI framework.
- **Methods are non-blocking and callable from any thread** (notably the UI
  thread). `Shell::write()` enqueues to the reader thread and returns immediately
  with an `Error` — it never blocks the caller on ADB flow control. (The blocking
  primitive still exists in the private engine's `AdbStream::write()`.)

### The `self` first argument

Every **session** callback takes the originating object as its first argument
(`Client*`, `Shell*`, `Sync*`). This lets a single listener instance serve
multiple objects — e.g. one screen handling several `Shell`s on one device, or
(future) several `Client`s for multiple devices. **One-shot** callbacks are
`std::function`s instead: the closure captures whatever context it needs, so no
`self` or correlation tag is required.

### Callback style by archetype

| Archetype | Examples | Callback style | `self` arg |
|---|---|---|---|
| **Session** (long-lived, interactive) | `Shell`, `Sync` | abstract-class listener (subclass it) | yes |
| **One-shot** (request → single result) | `exec`, each `Sync` op | `std::function` completion | no (closure) |

Rationale: a session has several callbacks (data/close) and persistent identity,
so an interface + `self` is natural; a one-shot has exactly one callback, so a
lambda is far more ergonomic and the closure is the correlation mechanism.
Filesystem fits both: the `sync:` stream is itself a **session**, but its
per-request *methods* are one-shot style.

### Lifetime

- Session objects are owned via `std::shared_ptr`, returned by the factory. The
  reader thread holds a strong ref while delivering a callback, so the object
  never dies mid-callback.
- The library holds the **listener** (the app object implementing the interface)
  as a `std::weak_ptr` and `lock()`s it before each dispatch. The app owns the
  listener's lifetime via a `std::shared_ptr`. Contract: call `obj->close()` to
  stop I/O; **dropping the listener's `shared_ptr` is enough to detach** — once
  the weak ref expires, no further callback references it. There is no `detach()`:
  the `lock()` skips the callback racelessly if the listener is gone, so the app
  only does its usual UI marshalling and never threads lifetime bookkeeping
  through the library. (Hand the listener in as a `shared_ptr`/`weak_ptr`; e.g. a
  screen passes a `shared_ptr` aliasing `shared_from_this()`.)
- **Every terminal callback fires exactly once** *if the listener is still alive*.
  `on_*_close` (sessions) and the one-shot completion `std::function` each run at
  most once — on success, on failure, or with `Error::Cancelled` when
  `Client::close()` tears things down. (A session's `on_*_close` is delivered
  through the weak listener, so it is skipped if the listener was already dropped;
  one-shot completions own their captures and always fire.)

### Errors — `adb::Error`

```cpp
enum class Error {
  Ok = 0,
  NotConnected,   // not Online yet, or already closed
  StreamClosed,   // operation on a stream the peer/we already closed
  QueueFull,      // non-blocking write backpressure limit hit
  Timeout,
  Rejected,       // the service refused to open
  Protocol,       // malformed packet / unexpected response
  Transport,      // USB / transfer-level error
  Cancelled,      // in-flight op aborted by Client::close()
};
const char* to_string(Error);
```

Synchronous methods return `Error`; async completions take it as the first
payload. Backpressure: `Shell::write()` returns `Error::QueueFull` once unsent
bytes exceed the per-stream cap (initial cap ≈ 64 KB; see implementation).

## Running the host tests

`test/` has both offline unit tests and device-backed integration tests. The
default command runs the unit suite and does not require a phone:

```sh
nix develop -c test/run.sh
TEST=core/test_crypto nix develop -c test/run.sh
```

Full-stack tests use the NVS/FreeRTOS host shims from `esp-devkit/idf_compat`.
`esp-devkit` is a source-only input of the Nix host-test shell: it is fetched
and pinned for host development only, and is not an ESP-IDF component
dependency. Build a full-stack test without running it as follows:

```sh
nix develop -c env BUILD_ONLY=1 TEST=test_client test/run.sh
```

The integration tests below require a connected and authorized Android device:

```sh
TEST=test_client nix develop -c test/run.sh
TEST=test_shell nix develop -c test/run.sh
TEST=test_sync nix develop -c test/run.sh
TEST=core/test_connect nix develop -c test/run.sh
```

Run `test_client` once and tap "Allow USB debugging?" to authorize the generated
key. The runner stops the desktop ADB server before libusb tests so it can claim
the USB interface. TCP tests take their device-specific values only from
environment variables:

```sh
ADB_TCP_TARGET=HOST:PORT \
  TEST=core/test_connect_tcp nix develop -c test/run.sh
ADB_PAIR_TARGET=HOST:PORT ADB_PAIR_CODE=PAIRING_CODE \
  TEST=core/test_pair_tcp nix develop -c test/run.sh
```

To test against a local `esp-devkit` checkout, override the source supplied by
the Nix shell through the environment. Replace the placeholder locally; do not
commit the resulting path:

```sh
nix develop -c env \
  ADB_IDF_COMPAT_DIR=/path/to/esp-devkit/idf_compat \
  BUILD_ONLY=1 TEST=test_client test/run.sh
```

Build artifacts go to `test/build/` (gitignored).

## ESP-IDF build smoke test

The host-test shell above does not contain a device cross-toolchain. The
repository also re-exports the ESP-IDF v6.0 environment pinned by `esp-devkit`;
it includes `idf.py`, the Xtensa/RISC-V toolchains, and the IDF Component
Manager:

```sh
nix develop .#idf -c idf.py --version
nix develop .#idf -c test/idf_smoke/run.sh
```

The default smoke matrix builds ESP32 in its forced TCP-only configuration,
all three transport selections on ESP32-S3, and the default USB+TCP selection
on ESP32-P4. Each case gets an isolated project, `sdkconfig`,
managed-component directory, dependency lock, and build directory below
`test/build/idf/`. Pass `target[:transport]` cases explicitly to select a
subset:

```sh
nix develop .#idf -c test/idf_smoke/run.sh esp32 esp32s3:usb esp32s3:tcp
```

The runner also checks `compile_commands.json`: USB-only must exclude SPAKE2,
and TCP-only must exclude the USB host source. Required Mbed TLS features are
selected automatically when TCP is enabled. The smoke configuration contains
no board, network, or credential settings.
