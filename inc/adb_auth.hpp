/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Process-wide ADB host identity settings.
 */

#pragma once

#include <string>

namespace adb {

// Set the comment appended to the Android-format RSA public key. Android uses
// this as the host name shown while authorizing or pairing the ADB host.
// The default is "esp-adb-host". Call this during application startup, before
// starting a Client connection or pair_tcp().
void set_public_key_comment(std::string comment);

}  // namespace adb
