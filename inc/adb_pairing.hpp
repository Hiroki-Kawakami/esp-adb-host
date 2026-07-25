/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Android 11+ six-digit Wireless debugging pairing.
 */

#pragma once

#include <cstdint>
#include <string>
#include <string_view>

#include "adb_config.hpp"

#if ADB_HAS_TCP_TRANSPORT

namespace adb {

enum class PairingError {
    Ok,
    InvalidTarget,
    InvalidCode,
    Connect,
    Timeout,
    Tls,
    KeyExport,
    Crypto,
    Protocol,
    Authentication,
};

const char* to_string(PairingError error);

struct PairingResult {
    PairingError error = PairingError::Protocol;
    std::string device_guid;

    explicit operator bool() const { return error == PairingError::Ok; }
};

// Pair using the persisted ADB identity used by Client::connect_tcp() and, when
// enabled, Client::connect_usb(). This call blocks through TCP, TLS, SPAKE2, and
// peer-info exchange; keep it off the UI thread.
PairingResult pair_tcp(const std::string& host, uint16_t port,
                       std::string_view code, uint32_t timeout_ms = 15000);

}  // namespace adb

#endif
