/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * ADB packet transport seam for USB and TCP.
 *
 * The connection layer does not know whether bytes go over USB or a socket. USB
 * is the only device/simulator split (esp-idf usb_host vs libusb); TCP uses the
 * same BSD-socket contract on both targets and can upgrade in place to TLS.
 */

#pragma once

#include <cstdint>
#include <memory>
#include <string>

#include "adb_config.hpp"
#include "adb_protocol.hpp"

#if ADB_HAS_TCP_TRANSPORT
#include "adb_crypto.hpp"  // RsaKey (start_tls)
#endif

namespace adb {

// The ADB interface is identified on USB by a fixed (class, subclass, protocol).
constexpr uint8_t kAdbClass = 0xFF;
constexpr uint8_t kAdbSubclass = 0x42;
constexpr uint8_t kAdbProtocol = 0x01;

enum class IoResult { Ok, Timeout, Error };

class Transport {
public:
    virtual ~Transport() = default;

    // Blocking write of a full packet (24-byte header, then payload) to the bulk
    // OUT endpoint. Returns false on error.
    virtual bool write_packet(const Packet& p) = 0;

    // Read one full packet from the bulk IN endpoint. Timeout lets the caller's
    // read loop stay responsive (e.g. to a close request) without treating an
    // idle bus as a disconnect.
    virtual IoResult read_packet(Packet& p) = 0;

    // Release the interface / handle. Idempotent.
    virtual void close() = 0;

#if ADB_HAS_TCP_TRANSPORT
    // Upgrade the TCP stream for the ADB STARTTLS handshake.
    virtual bool start_tls(const RsaKey& key) { return false; }
#endif
};

#if ADB_HAS_USB_TRANSPORT
// Find and open the first connected Android device exposing an ADB interface.
// Returns nullptr if none is found or the open fails. Per-target implementation.
std::unique_ptr<Transport> open_usb_transport();
#endif

#if ADB_HAS_TCP_TRANSPORT
// Open an ADB-over-TCP connection to host:port (a device already listening via
// `adb tcpip` / wireless debugging). Returns nullptr on resolve/connect failure.
// Same implementation on both targets (BSD sockets / lwip), so it is not part of
// the USB device/simulator split.
std::unique_ptr<Transport> open_tcp_transport(const std::string& host, uint16_t port);
#endif

}  // namespace adb
