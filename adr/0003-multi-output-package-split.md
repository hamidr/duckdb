# ADR-0003: Multi-Output Package Split (out/lib/dev)

**Status:** Accepted
**Date:** 2026-02-11
**Related:** ADR-0001

## Context

DuckDB installs three categories of artifacts:
1. The `duckdb` CLI binary.
2. Shared library (`libduckdb.{so,dylib}`), static library (`libduckdb_static.a`), and vendored static libs.
3. C/C++ headers (`duckdb.h`, `duckdb.hpp`, `duckdb/` tree) and CMake package config files.

A single-output Nix package forces consumers to pull in all three categories even if they only need one. A CI job running SQL scripts only needs the binary; a C++ project linking against DuckDB needs headers and the library but not the CLI.

## Decision

Split the derivation into three Nix outputs:

| Output | Contents | Typical consumer |
|--------|----------|-----------------|
| `out` | `bin/duckdb` CLI | End users, CI scripts |
| `lib` | `.so`/`.dylib`/`.a` libraries | Applications linking DuckDB |
| `dev` | Headers, CMake config | C/C++ projects at build time |

This is done via `outputs = [ "out" "lib" "dev" ];` in the derivation. Nix's `cmake` setup hook and fixup phase automatically route installed files to the correct output based on path (`bin/` to `out`, `lib/` to `lib`, `include/` and `lib/cmake/` to `dev`).

## Consequences

- Downstream Nix derivations can depend on only `duckdb.lib` or `duckdb.dev` without pulling in the CLI.
- `nix build .#duckdb` links `result` to `out` (the CLI) by default — the most common use case.
- The three-output split matches the convention used by the upstream nixpkgs DuckDB package, making migration between the two straightforward.
- The CMake config files are moved from `lib` to `dev` during fixup, so `find_package(DuckDB)` works when only `dev` is in the include path.
