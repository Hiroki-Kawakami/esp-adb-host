#!/bin/sh
# Build the component as part of a minimal ESP-IDF application.
#
# Cases use target[:transport], where transport is default, usb, or tcp:
#   nix develop .#idf -c test/idf_smoke/run.sh esp32:default esp32s3:usb
set -eu

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
component_dir=$(CDPATH= cd "$script_dir/../.." && pwd)
output_root="$component_dir/test/build/idf"

if ! command -v idf.py >/dev/null 2>&1; then
    echo "idf.py not found; run through: nix develop .#idf -c $0" >&2
    exit 1
fi

if [ -z "${IDF_PATH:-}" ]; then
    echo "IDF_PATH is not set; run through: nix develop .#idf -c $0" >&2
    exit 1
fi

if [ "$#" -eq 0 ]; then
    set -- \
        esp32:default \
        esp32s3:default \
        esp32s3:usb \
        esp32s3:tcp \
        esp32p4:default
fi

mkdir -p "$output_root"

assert_compiled() {
    compile_commands=$1
    source_path=$2
    expected=$3

    if grep -Fq "$component_dir/$source_path" "$compile_commands"; then
        actual=1
    else
        actual=0
    fi
    if [ "$actual" != "$expected" ]; then
        echo "unexpected source selection: $source_path compiled=$actual expected=$expected" >&2
        exit 1
    fi
}

assert_dependency() {
    lock_file=$1
    dependency=$2
    expected=$3

    if grep -Fq "  $dependency:" "$lock_file"; then
        actual=1
    else
        actual=0
    fi
    if [ "$actual" != "$expected" ]; then
        echo "unexpected dependency: $dependency resolved=$actual expected=$expected" >&2
        exit 1
    fi
}

config_enabled() {
    config_file=$1
    config_name=$2
    grep -Fqx "$config_name=y" "$config_file"
}

for build_case in "$@"; do
    case "$build_case" in
        *:*)
            target=${build_case%%:*}
            transport=${build_case#*:}
            ;;
        *)
            target=$build_case
            transport=default
            ;;
    esac

    case "$target" in
        *[!a-z0-9]*)
            echo "invalid ESP-IDF target: $target" >&2
            exit 1
            ;;
    esac

    case "$transport" in
        default)
            transport_defaults=
            ;;
        usb|tcp)
            transport_defaults="$script_dir/transport-$transport.defaults"
            ;;
        *)
            echo "invalid transport mode: $transport" >&2
            exit 1
            ;;
    esac

    case_dir="$output_root/$target/$transport"
    project_dir="$case_dir/project"
    build_dir="$case_dir/build"
    sdkconfig="$build_dir/sdkconfig"
    sdkconfig_defaults="$project_dir/sdkconfig.defaults"

    mkdir -p "$project_dir/main"
    cp "$script_dir/CMakeLists.txt" "$project_dir/CMakeLists.txt"
    cp "$script_dir/sdkconfig.defaults" "$sdkconfig_defaults"
    cp "$script_dir/main/CMakeLists.txt" "$project_dir/main/CMakeLists.txt"
    cp "$script_dir/main/main.cpp" "$project_dir/main/main.cpp"
    if [ -n "$transport_defaults" ]; then
        cp "$transport_defaults" "$project_dir/transport.defaults"
        sdkconfig_defaults="$sdkconfig_defaults;$project_dir/transport.defaults"
    fi

    echo "[idf-build] target=$target transport=$transport"
    (
        cd "$project_dir"
        idf.py -B "$build_dir" \
            -D "IDF_TARGET=$target" \
            -D "SDKCONFIG=$sdkconfig" \
            -D "SDKCONFIG_DEFAULTS=$sdkconfig_defaults" \
            -D "ADB_COMPONENT_DIR=$component_dir" \
            build
    )

    if config_enabled "$sdkconfig" CONFIG_ADB_USB_TRANSPORT_ENABLED; then
        expect_usb=1
    else
        expect_usb=0
    fi
    if config_enabled "$sdkconfig" CONFIG_ADB_TCP_TRANSPORT_ENABLED; then
        expect_tcp=1
    else
        expect_tcp=0
    fi

    case "$transport:$expect_usb:$expect_tcp" in
        default:*|usb:1:0|tcp:0:1)
            ;;
        *)
            echo "Kconfig did not select requested transport: $transport" >&2
            exit 1
            ;;
    esac

    assert_compiled "$build_dir/compile_commands.json" \
        "src/core/transport_usbhost.cpp" "$expect_usb"
    assert_compiled "$build_dir/compile_commands.json" \
        "src/core/adb_spake2.cpp" "$expect_tcp"
    assert_dependency "$project_dir/dependencies.lock" \
        "espressif/usb" "$expect_usb"
done
