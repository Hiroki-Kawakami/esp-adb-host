/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 */

#include "adb_pairing.hpp"

#include "adb_keystore.hpp"
#include "adb_pairing_internal.hpp"

namespace adb {

PairingResult pair_tcp(const std::string& host, uint16_t port,
                       std::string_view code, uint32_t timeout_ms) {
    auto key = load_or_create_key();
    if (!key) {
        return {PairingError::Crypto, {}};
    }
    return pair_tcp_with_key(host, port, code, *key, timeout_ms);
}

}  // namespace adb
