{
  description = "Reusable ADB host component development environment";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    flake-utils.url = "github:numtide/flake-utils";
    esp-devkit-src = {
      url = "github:Hiroki-Kawakami/esp-devkit";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, flake-utils, esp-devkit-src }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        hostTestShell = pkgs.mkShell {
          packages = [
            pkgs.gcc
            pkgs.pkg-config
            pkgs.mbedtls_4
            pkgs.boringssl
            pkgs.libusb1
            pkgs.cjson
            pkgs.android-tools
          ];

          # esp-devkit is a source-only, host-test dependency. It is not part of
          # the ESP-IDF component dependency graph.
          ADB_IDF_COMPAT_DIR = "${esp-devkit-src}/idf_compat";
        };
      in {
        devShells = {
          default = hostTestShell;
          host-test = hostTestShell;
        };
      });
}
