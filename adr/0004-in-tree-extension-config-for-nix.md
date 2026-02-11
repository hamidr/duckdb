# ADR-0004: Use In-Tree Extension Config for Nix Builds

**Status:** Accepted
**Date:** 2026-02-11
**Related:** ADR-0001

## Context

DuckDB has a layered extension configuration system:
1. `extension/extension_config.cmake` — base config, always loaded (core_functions, parquet, jemalloc on Linux x86-64).
2. `extension/extension_config_local.cmake` — developer overrides, gitignored.
3. `.github/config/in_tree_extensions.cmake` — CI config that adds autocomplete, icu, json, tpcds, tpch.
4. Custom configs via `DUCKDB_EXTENSION_CONFIGS` CMake variable.

The question is which set of extensions the Nix package should include.

## Decision

Point `DUCKDB_EXTENSION_CONFIGS` at `.github/config/in_tree_extensions.cmake` — the same config used by DuckDB's own CI. This builds: autocomplete, core_functions, icu, json, parquet, tpcds, tpch.

```nix
(lib.cmakeFeature "DUCKDB_EXTENSION_CONFIGS"
  "${finalAttrs.src}/.github/config/in_tree_extensions.cmake")
```

We reference `finalAttrs.src` (the Nix store path of the source) to get an absolute path that works during the CMake configure phase.

## Consequences

- The Nix-built DuckDB ships with the same extensions as the CI-tested builds, avoiding "missing extension" surprises.
- Users who want a different extension set can override `cmakeFlags` in a Nix overlay or create a wrapper derivation.
- jemalloc is loaded automatically by the base config on Linux x86-64 — the in-tree config does not duplicate this, so it still applies.
- Out-of-tree extensions (httpfs, postgres_scanner, etc.) require network access during build and are not included. These could be added as separate derivations that depend on `duckdb.dev` if needed in the future.
