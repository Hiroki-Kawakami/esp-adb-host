/*
 * SPDX-License-Identifier: MIT
 * Copyright (c) 2026 Hiroki Kawakami
 *
 * Build-only ESP-IDF smoke application. The volatile gate keeps every public
 * transport entry point linked without performing I/O if the image is flashed.
 */

#include "adb.hpp"

namespace {

volatile bool exercise_transports = false;

}  // namespace

extern "C" void app_main()
{
    if (!exercise_transports) {
        return;
    }

#if ADB_HAS_USB_TRANSPORT
    auto usb = adb::Client::connect_usb({});
#endif

#if ADB_HAS_TCP_TRANSPORT
    auto tcp = adb::Client::connect_tcp("ADB_TEST_HOST", 1, {});
    auto pairing = adb::pair_tcp("ADB_TEST_HOST", 1, "PAIR_CODE");
    tcp->close();
    (void) pairing;
#endif

#if ADB_HAS_USB_TRANSPORT
    adb::set_usb_host_reset_hook(nullptr);
    usb->close();
#endif
}
