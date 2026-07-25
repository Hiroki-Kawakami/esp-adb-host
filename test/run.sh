#!/bin/sh
# Build and run the single adb component's host tests. Public API tests live
# beside this runner; private protocol-engine tests use the core/ prefix:
#   nix develop -c components/adb/test/run.sh
#   TEST=test_shell nix develop -c components/adb/test/run.sh
#   TEST=core/test_crypto nix develop -c components/adb/test/run.sh
#   TEST=core/test_connect nix develop -c components/adb/test/run.sh
set -e

test_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
component_dir=$(CDPATH= cd "$test_dir/.." && pwd)
project_dir=$(CDPATH= cd "$component_dir/../.." && pwd)
compat_dir="$project_dir/esp-devkit/idf_compat"
core_dir="$component_dir/src/core"
core_inc="$core_dir/include"
build_dir="$test_dir/build"
mkdir -p "$build_dir"

if ! command -v g++ >/dev/null 2>&1; then
    echo "g++ not found — run inside the nix dev shell:" >&2
    echo "  nix develop -c $0" >&2
    exit 1
fi

TEST=${TEST:-test_client}
case "$TEST" in
    core/*)
        test_name=${TEST#core/}
        test_src="$test_dir/core/$test_name.cpp"
        test_layer=core
        ;;
    *)
        test_name=$TEST
        test_src="$test_dir/$test_name.cpp"
        test_layer=public
        ;;
esac
[ -f "$test_src" ] || {
    echo "no such test: $test_src" >&2
    exit 1
}

test_bin="$build_dir/$(printf '%s' "$TEST" | tr / _)"

# Pure core tests need neither a device nor the ESP-IDF compatibility shims.
if [ "$test_layer" = core ]; then
    case "$test_name" in
        test_crypto)
            standalone_src="$core_dir/adb_crypto.cpp"
            standalone_libs=""
            ;;
        test_spake2)
            standalone_src="$core_dir/adb_spake2.cpp"
            standalone_libs=""
            ;;
        test_spake2_boringssl)
            standalone_src="$core_dir/adb_spake2.cpp"
            standalone_libs="-lcrypto"
            ;;
        test_pairing_crypto_boringssl)
            standalone_src="$core_dir/adb_pairing_crypto.cpp"
            standalone_libs="-lcrypto"
            ;;
        test_pairing_protocol)
            standalone_src="$core_dir/adb_pairing_protocol.cpp"
            standalone_libs=""
            ;;
        test_tls_exporter_boringssl)
            standalone_src="$core_dir/adb_crypto.cpp $core_dir/adb_tls_stream.cpp"
            standalone_libs="-lssl -lcrypto -lpthread"
            ;;
        *)
            standalone_src=""
            standalone_libs=""
            ;;
    esac
    if [ -n "$standalone_src" ]; then
        echo "[build] $TEST"
        g++ -std=c++17 -I"$component_dir/inc" -I"$core_inc" -I"$core_dir" \
            "$test_src" $standalone_src \
            $(pkg-config --cflags --libs mbedtls mbedcrypto mbedx509) \
            $standalone_libs -o "$test_bin"
        if [ "${BUILD_ONLY:-0}" = 1 ]; then
            echo "[build-only] $TEST"
            exit 0
        fi
        echo "[run] $TEST"
        exec "$test_bin"
    fi
fi

# Full-stack tests use the host NVS/FreeRTOS compatibility layer.
compat_objs=""
for compat_src in nvs esp_err freertos_task freertos_queue freertos_port \
                  freertos_timers freertos_event_groups esp_timer; do
    compat_obj="$build_dir/$compat_src.o"
    [ -f "$compat_obj" ] ||
        gcc -c "$compat_dir/src/$compat_src.c" \
            -I"$compat_dir/include" -o "$compat_obj"
    compat_objs="$compat_objs $compat_obj"
done

echo "[build] $TEST"
if [ "$test_layer" = public ]; then
    public_src="
        $component_dir/src/adb_client.cpp
        $component_dir/src/adb_error.cpp
        $component_dir/src/adb_pairing.cpp
        $component_dir/src/adb_raw_stream.cpp
        $component_dir/src/adb_shell.cpp
        $component_dir/src/adb_sync.cpp"
else
    public_src=""
fi

g++ -std=c++17 \
    -I"$component_dir/inc" -I"$core_inc" -I"$core_dir" \
    -I"$compat_dir/include" \
    "$test_src" \
    $public_src \
    "$core_dir/adb_protocol.cpp" "$core_dir/adb_crypto.cpp" \
    "$core_dir/adb_keystore.cpp" "$core_dir/adb_spake2.cpp" \
    "$core_dir/adb_pairing_crypto.cpp" "$core_dir/adb_pairing_protocol.cpp" \
    "$core_dir/adb_pairing.cpp" "$core_dir/adb_connection.cpp" \
    "$core_dir/adb_stream.cpp" "$core_dir/transport_libusb.cpp" \
    "$core_dir/adb_tcp_socket.cpp" "$core_dir/adb_tls_stream.cpp" \
    "$core_dir/transport_tcp.cpp" \
    $compat_objs \
    $(pkg-config --cflags --libs mbedtls mbedcrypto mbedx509 libusb-1.0 libcjson) \
    -lpthread -o "$test_bin"

if [ "${BUILD_ONLY:-0}" = 1 ]; then
    echo "[build-only] $TEST"
    exit 0
fi

case "$TEST" in
    core/test_connect_tcp|core/test_pair_tcp)
        echo "[run] $TEST"
        ;;
    *)
        echo "[run] adb kill-server; $TEST"
        adb kill-server >/dev/null 2>&1 || true
        ;;
esac
exec "$test_bin"
