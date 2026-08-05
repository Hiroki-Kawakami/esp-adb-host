/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Public umbrella for the reusable ADB host component.
 *
 * The protocol engine, transport implementations, and persisted identity are
 * private implementation details. See README.md and docs/<surface>.md.
 *
 * Umbrella header; each slice adds to it.
 */

#pragma once

#include "adb_auth.hpp"
#include "adb_config.hpp"
#include "adb_client.hpp"
#include "adb_connection_state.hpp"
#include "adb_error.hpp"
#include "adb_raw_stream.hpp"
#include "adb_shell.hpp"
#include "adb_sync.hpp"

#if ADB_HAS_TCP_TRANSPORT
#include "adb_pairing.hpp"
#endif

#if ADB_HAS_USB_TRANSPORT
#include "adb_usb.hpp"
#endif
