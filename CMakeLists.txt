# ADB host component. The object API, protocol engine, authentication,
# services, and platform transports are one distribution/build unit. Only inc/
# is public; the wire engine and concrete transport/key types stay private.
set(ADB_COMMON_SRCS
    "src/adb_client.cpp"
    "src/adb_error.cpp"
    "src/adb_raw_stream.cpp"
    "src/adb_shell.cpp"
    "src/adb_sync.cpp"
    "src/core/adb_protocol.cpp"
    "src/core/adb_crypto.cpp"
    "src/core/adb_keystore.cpp"
    "src/core/adb_connection.cpp"
    "src/core/adb_stream.cpp")

set(ADB_TCP_SRCS
    "src/adb_pairing.cpp"
    "src/core/adb_spake2.cpp"
    "src/core/adb_pairing_crypto.cpp"
    "src/core/adb_pairing_protocol.cpp"
    "src/core/adb_pairing.cpp"
    "src/core/adb_tcp_socket.cpp"
    "src/core/adb_tls_stream.cpp"
    "src/core/transport_tcp.cpp")

if(ESP_PLATFORM)
    set(adb_srcs ${ADB_COMMON_SRCS})
    # Keep built-in requirements available during initial component discovery.
    # The managed USB dependency is injected conditionally by idf_component.yml.
    set(adb_priv_requires freertos lwip mbedtls nvs_flash)

    if(CONFIG_ADB_USB_TRANSPORT_ENABLED)
        list(APPEND adb_srcs "src/core/transport_usbhost.cpp")
    endif()

    if(CONFIG_ADB_TCP_TRANSPORT_ENABLED)
        list(APPEND adb_srcs ${ADB_TCP_SRCS})
    endif()

    idf_component_register(
        SRCS ${adb_srcs}
        INCLUDE_DIRS "inc"
        PRIV_INCLUDE_DIRS "src/core" "src/core/include"
        PRIV_REQUIRES ${adb_priv_requires})
else()
    # Host simulator: libusb/mbedTLS are linked by simulator/CMakeLists.txt and
    # NVS/FreeRTOS come from idf_compat.
    idf_component_register(
        SRCS ${ADB_COMMON_SRCS}
             ${ADB_TCP_SRCS}
             "src/core/transport_libusb.cpp"
        INCLUDE_DIRS "inc"
        PRIV_INCLUDE_DIRS "src/core" "src/core/include")
endif()
