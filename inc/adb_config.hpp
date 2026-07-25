/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Compile-time transport availability for the public API.
 */

#pragma once

#ifdef ESP_PLATFORM
#include "sdkconfig.h"

#if defined(CONFIG_ADB_USB_TRANSPORT_ENABLED) && \
    CONFIG_ADB_USB_TRANSPORT_ENABLED
#define ADB_HAS_USB_TRANSPORT 1
#else
#define ADB_HAS_USB_TRANSPORT 0
#endif

#if defined(CONFIG_ADB_TCP_TRANSPORT_ENABLED) && \
    CONFIG_ADB_TCP_TRANSPORT_ENABLED
#define ADB_HAS_TCP_TRANSPORT 1
#else
#define ADB_HAS_TCP_TRANSPORT 0
#endif

#else

// The host simulator always builds both transports.
#define ADB_HAS_USB_TRANSPORT 1
#define ADB_HAS_TCP_TRANSPORT 1

#endif
