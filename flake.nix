{
  description = "DuckDB — an embeddable SQL OLAP database";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      perSystem = { pkgs, lib, system, self', ... }: let
        # Version derived from the latest git tag in the repo.
        # Bump this when you check out a new release tag.
        version = "1.4.4";
        rev = "344094eb03";
      in {
        packages = {
          duckdb = pkgs.stdenv.mkDerivation (finalAttrs: {
            pname = "duckdb";
            inherit version;
            src = lib.cleanSource ./.;

            outputs = [ "out" "lib" "dev" ];

            nativeBuildInputs = with pkgs; [
              cmake
              ninja
              python3
            ];

            buildInputs = with pkgs; [
              openssl
            ];

            cmakeFlags = [
              (lib.cmakeFeature "DUCKDB_EXTENSION_CONFIGS"
                "${finalAttrs.src}/.github/config/in_tree_extensions.cmake")
              # No .git dir in the Nix sandbox — inject the version string directly.
              (lib.cmakeFeature "OVERRIDE_GIT_DESCRIBE" "v${version}-0-g${rev}")
              (lib.cmakeBool "BUILD_UNITTESTS" false)
            ];

            meta = {
              description = "Embeddable SQL OLAP Database Management System";
              homepage = "https://duckdb.org/";
              license = lib.licenses.mit;
              mainProgram = "duckdb";
              platforms = lib.platforms.all;
            };
          });

          default = self'.packages.duckdb;
        };

        devShells.default = pkgs.mkShell {
          inputsFrom = [ self'.packages.duckdb ];

          packages = with pkgs; [
            ccache
            clang-tools        # clang-format, clang-tidy, clangd
          ] ++ lib.optionals pkgs.stdenv.isLinux [
            gdb
            valgrind
            linuxPackages.perf
          ] ++ lib.optionals pkgs.stdenv.isDarwin [
            lldb
          ];

          shellHook = ''
            # Generate compile_commands.json for clangd (expected in build/clangd/ by .clangd config).
            # Only re-runs if CMakeCache.txt is missing (i.e. first time or after clean).
            if [ ! -f build/clangd/CMakeCache.txt ]; then
              echo "Generating compile_commands.json for clangd..."
              cmake -B build/clangd -G Ninja -DCMAKE_BUILD_TYPE=Debug .
            fi
          '';
        };

        # Quick check: does the package build and report its version?
        checks.default = self'.packages.duckdb;
      };
    };
}
