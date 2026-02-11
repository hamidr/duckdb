# ADR-0002: Override Git Describe in Nix Build

**Status:** Accepted
**Date:** 2026-02-11
**Supersedes:** None
**Related:** ADR-0001

## Context

DuckDB's CMake build derives its version string from `git describe --tags`. In the Nix sandbox, there is no `.git` directory — the source is a clean copy in `/nix/store`. Without intervention, the build either fails at version detection or falls back to a placeholder version like `v0.0.0`.

The upstream CMake already supports an `OVERRIDE_GIT_DESCRIBE` flag for exactly this scenario (used by CI and the nixpkgs upstream derivation).

## Decision

Pass `OVERRIDE_GIT_DESCRIBE` as a CMake flag in the flake, with the format `v<version>-0-g<short-rev>`:

```nix
(lib.cmakeFeature "OVERRIDE_GIT_DESCRIBE" "v${version}-0-g${rev}")
```

The `version` and `rev` are defined as `let` bindings at the top of `perSystem`, making them easy to find and update.

The `-0-` in the middle means "0 commits since tag" — this matches the format `git describe` produces when HEAD is exactly at a tag. For development builds from `main` (where HEAD is ahead of the last tag), the `rev` still identifies the exact commit.

## Consequences

- The built binary reports the correct version (`duckdb --version` outputs `v1.4.4 (Andium) 344094eb03`).
- Version must be updated manually in `flake.nix` when the repo moves to a new tag. This is a one-line change and is impossible to forget if you check `duckdb --version` after building.
- This is the same approach used by the official nixpkgs DuckDB derivation, so it's a well-tested pattern.
