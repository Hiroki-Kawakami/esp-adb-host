#!/bin/sh
# Build the component as part of a minimal ESP-IDF application.
#
# The default matrix covers the USB-capable targets supported by the current
# implementation. ESP32 is added after the TCP-only transport option exists:
#   nix develop .#idf -c test/idf_smoke/run.sh esp32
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
    set -- esp32s3 esp32p4
fi

mkdir -p "$output_root"

for target in "$@"; do
    case "$target" in
        *[!a-z0-9]*)
            echo "invalid ESP-IDF target: $target" >&2
            exit 1
            ;;
    esac

    case_dir="$output_root/$target"
    project_dir="$case_dir/project"
    build_dir="$case_dir/build"
    sdkconfig="$build_dir/sdkconfig"

    mkdir -p "$project_dir/main"
    cp "$script_dir/CMakeLists.txt" "$project_dir/CMakeLists.txt"
    cp "$script_dir/sdkconfig.defaults" "$project_dir/sdkconfig.defaults"
    cp "$script_dir/main/CMakeLists.txt" "$project_dir/main/CMakeLists.txt"
    cp "$script_dir/main/main.cpp" "$project_dir/main/main.cpp"

    echo "[idf-build] target=$target"
    (
        cd "$project_dir"
        idf.py -B "$build_dir" \
            -D "IDF_TARGET=$target" \
            -D "SDKCONFIG=$sdkconfig" \
            -D "SDKCONFIG_DEFAULTS=$project_dir/sdkconfig.defaults" \
            -D "ADB_COMPONENT_DIR=$component_dir" \
            build
    )
done
