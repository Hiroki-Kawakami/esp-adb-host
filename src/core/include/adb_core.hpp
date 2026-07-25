/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Private ADB protocol-engine umbrella used inside the adb component and tests.
 *
 * Only the host side of the protocol is implemented.
 *
 * Internal layering:
 *   adb_protocol   — pure wire format (amessage/apacket, checksum, codec)
 *   adb_crypto     — RSA-2048 keygen / signing / Android pubkey (mbedTLS, shared)
 *   adb_keystore   — RSA private key persistence in NVS (C API, shared)
 *   transport      — USB/TCP byte pipes; USB is the device/simulator split
 *   adb_pairing    — TLS/SPAKE2 six-digit wireless-debugging pairing
 *   adb_connection — CNXN handshake + AUTH state machine, packet dispatch
 *   adb_stream     — A_OPEN/OKAY/WRTE/CLSE stream multiplexing
 *
 * This header is private to the component and its core tests.
 */

#pragma once

#include "adb_protocol.hpp"
#include "adb_crypto.hpp"
#include "adb_keystore.hpp"
#include "adb_pairing_internal.hpp"
#include "adb_transport.hpp"
#include "adb_stream.hpp"
#include "adb_connection.hpp"
