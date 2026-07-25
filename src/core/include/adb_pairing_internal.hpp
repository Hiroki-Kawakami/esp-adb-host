/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Android 11+ six-digit Wireless debugging pairing. This is the one-shot
 * pairing-port protocol, not the later ADB connection on its separate port.
 */

#pragma once

#include "adb_pairing.hpp"
#include "adb_crypto.hpp"

namespace adb {

// Pair `key` with the device using exactly six ASCII digits. The call blocks
// through TCP, TLS, SPAKE2, and peer-info exchange; keep it off the UI thread.
// On success, reuse the same key for the normal ADB-over-TCP connection.
PairingResult pair_tcp_with_key(const std::string& host, uint16_t port,
                                std::string_view code, const RsaKey& key,
                                uint32_t timeout_ms);

}  // namespace adb
