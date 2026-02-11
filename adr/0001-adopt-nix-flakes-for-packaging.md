# ADR-0001: Adopt Nix Flakes for Packaging DuckDB

**Status:** Accepted
**Date:** 2026-02-11

## Context

DuckDB is built with CMake and has historically relied on `make` wrapper targets for developer workflows. Build reproducibility depends on each developer's system-installed toolchain (compiler version, CMake version, Python version, OpenSSL). This creates "works on my machine" issues and makes onboarding friction proportional to how different a new contributor's system is from CI.

We needed a way to:
- Produce reproducible builds independent of host system state.
- Provide a single-command developer environment with all required tooling.
- Support all target platforms (x86_64/aarch64, Linux/macOS).

Alternatives considered:
- **Docker/devcontainer:** Solves Linux reproducibility but adds overhead on macOS (VM layer), doesn't natively support macOS builds, and is heavier than needed for a build environment.
- **Makefile-only (status quo):** No reproducibility guarantees. Each developer must install cmake, ninja, python3, openssl, clang-tools manually.
- **Plain Nix (no flakes):** Works but lacks the standardized interface (`nix build`, `nix develop`) and lock file that flakes provide.

## Decision

Use **Nix Flakes** with the **flake-parts** framework to define the DuckDB package and developer shell in `flake.nix` at the repository root.

flake-parts was chosen over raw flake boilerplate because it eliminates the per-system repetition (`lib.genAttrs systems ...`) via its `perSystem` module pattern, and provides a standard structure that scales if we add more outputs (e.g., Python bindings, extension packages) later.

## Consequences

**Benefits:**
- `nix build` produces a bit-for-bit reproducible DuckDB binary with all in-tree extensions.
- `nix develop` drops into a shell with cmake, ninja, python3, openssl, ccache, clang-tools — no manual setup.
- `flake.lock` pins exact nixpkgs revision, ensuring all contributors build against the same toolchain.
- Three split outputs (`out`, `lib`, `dev`) allow downstream consumers to depend on only what they need.

**Trade-offs accepted:**
- Developers need Nix installed (with flakes enabled). This is opt-in — the existing `make` workflow remains untouched.
- `version` and `rev` in `flake.nix` must be bumped manually when cutting a release (no `.git` in the Nix sandbox to auto-detect).
- First build is slow (compiles everything from scratch). Subsequent builds benefit from the Nix store cache.
- The `flake.lock` must be updated periodically (`nix flake update`) to pick up nixpkgs security patches and toolchain updates.
