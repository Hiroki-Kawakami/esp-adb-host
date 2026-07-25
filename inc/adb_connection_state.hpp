/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Public connection lifecycle shared by Client and its listener.
 */

#pragma once

namespace adb {

enum class ConnectionState {
    Offline,       // not started
    Connecting,    // CNXN sent, awaiting response
    Authorizing,   // device challenged us; signature/pubkey in flight
    Unauthorized,  // public key sent; waiting for the user to tap "Allow"
    Online,        // authenticated; banner available
    Closed,        // transport error / stopped
};

const char* to_string(ConnectionState state);

}  // namespace adb
