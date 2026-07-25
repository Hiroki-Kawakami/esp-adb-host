cmake_minimum_required(VERSION 3.16)

if(NOT DEFINED ADB_COMPONENT_DIR)
    message(FATAL_ERROR
        "ADB_COMPONENT_DIR must point to the esp-adb-host component root")
endif()

get_filename_component(ADB_COMPONENT_DIR "${ADB_COMPONENT_DIR}" REALPATH)
if(NOT EXISTS "${ADB_COMPONENT_DIR}/idf_component.yml")
    message(FATAL_ERROR
        "ADB_COMPONENT_DIR is not an esp-adb-host component: ${ADB_COMPONENT_DIR}")
endif()

list(APPEND EXTRA_COMPONENT_DIRS "${ADB_COMPONENT_DIR}")
set(COMPONENTS main)

include($ENV{IDF_PATH}/tools/cmake/project.cmake)
project(adb_idf_smoke)
