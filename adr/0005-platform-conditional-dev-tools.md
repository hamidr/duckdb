# ADR-0005: Platform-Conditional Developer Tools in Dev Shell

**Status:** Accepted
**Date:** 2026-02-11
**Related:** ADR-0001

## Context

The `nix develop` shell needs debugging and profiling tools alongside the build dependencies. However, tool availability varies by platform:

- **valgrind**: Marked as broken on macOS (darwin) in nixpkgs. Not usable there.
- **gdb**: Not commonly used on macOS (lldb is the native debugger). Available but redundant.
- **lldb**: The standard debugger on macOS. Available on Linux but less common.
- **perf**: Linux-only kernel tool. Does not exist on macOS.

Attempting to include unavailable or broken packages causes `nix flake check` and `nix develop` to fail on that platform.

## Decision

Split developer tools by platform:

```nix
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
```

Cross-platform tools (ccache, clang-tools) are always included. Platform-specific debuggers and profilers are conditionally added.

## Consequences

- `nix develop` works on all four supported systems without `allowBroken` or platform-specific workarounds.
- Linux developers get gdb + valgrind + perf. macOS developers get lldb. Both get clangd/clang-format/clang-tidy.
- If valgrind becomes available on darwin in the future, it can be moved to the cross-platform list.
- Developers who want additional tools (e.g., gdb on macOS via Homebrew) can add them outside the Nix shell — this only sets the baseline.
