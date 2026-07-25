/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Board integration hooks for the ESP-IDF USB transport.
 */

#pragma once

#include "adb_config.hpp"

#if ADB_HAS_USB_TRANSPORT

namespace adb {

// Optional hook to reset the USB host port, so a device already attached when
// the transport opens re-attaches with a clean connect edge. The component has
// no board/VBUS knowledge; the application supplies the mechanism.
using UsbHostResetHook = void (*)();
void set_usb_host_reset_hook(UsbHostResetHook hook);

}  // namespace adb

#endif
