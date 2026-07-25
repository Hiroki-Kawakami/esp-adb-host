# ADB host component. The object API, protocol engine, authentication,
# services, and platform transports are one distribution/build unit. Only inc/
# is public; the wire engine and concrete transport/key types stay private.
set(ADB_COMMON_SRCS
    "src/adb_client.cpp"
    "src/adb_error.cpp"
    "src/adb_pairing.cpp"
    "src/adb_raw_stream.cpp"
    "src/adb_shell.cpp"
    "src/adb_sync.cpp"
    "src/core/adb_protocol.cpp"
    "src/core/adb_crypto.cpp"
    "src/core/adb_keystore.cpp"
    "src/core/adb_spake2.cpp"
    "src/core/adb_pairing_crypto.cpp"
    "src/core/adb_pairing_protocol.cpp"
    "src/core/adb_pairing.cpp"
    "src/core/adb_tcp_socket.cpp"
    "src/core/adb_tls_stream.cpp"
    "src/core/adb_connection.cpp"
    "src/core/adb_stream.cpp"
    "src/core/transport_tcp.cpp")

if(ESP_PLATFORM)
    idf_component_register(
        SRCS ${ADB_COMMON_SRCS}
             "src/core/transport_usbhost.cpp"
        INCLUDE_DIRS "inc"
        PRIV_INCLUDE_DIRS "src/core" "src/core/include"
        PRIV_REQUIRES freertos mbedtls nvs_flash usb lwip)
else()
    # Host simulator: libusb/mbedTLS are linked by simulator/CMakeLists.txt and
    # NVS/FreeRTOS come from idf_compat.
    idf_component_register(
        SRCS ${ADB_COMMON_SRCS}
             "src/core/transport_libusb.cpp"
        INCLUDE_DIRS "inc"
        PRIV_INCLUDE_DIRS "src/core" "src/core/include")
endif()
