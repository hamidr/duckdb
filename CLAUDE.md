# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What is DuckDB?

DuckDB is a high-performance analytical (OLAP) database system written in C++11. It runs in-process (no separate server) and is available as a CLI tool and library with bindings for Python, R, Java, Node.js, and WebAssembly.

## Build Commands

```bash
make                  # Release build (default)
make debug            # Debug build (with sanitizers, no optimizations)
make reldebug         # Release with debug symbols
make relassert        # Release with assertions enabled
GEN=ninja make debug  # Use Ninja for faster parallel builds
```

Control parallelism: `CMAKE_BUILD_PARALLEL_LEVEL=4 GEN=ninja make`

### Build with extensions

```bash
BUILD_EXTENSIONS="json;icu;httpfs" make
BUILD_ALL_EXT=1 make                        # All extensions
```

Default extensions (always built): `core_functions`, `parquet`, `jemalloc` (Linux x86-64 only).

For local extension development, create `extension/extension_config_local.cmake` (gitignored).

## Testing

### Running tests

```bash
make unit                                             # Fast tests (~1 min, debug build)
make allunit                                          # All tests (~1 hour, release build)
build/debug/test/unittest                             # Run fast tests directly
build/debug/test/unittest "test/sql/order/test_limit.test"  # Run a specific .test file
build/debug/test/unittest "test_limit"                # Partial name match
build/debug/test/unittest "*"                         # All tests including slow ones
build/release/test/unittest "[sqlitelogic]"           # SQLite compatibility tests
```

### Writing tests

**Strongly prefer sqllogictest `.test` files** over C++ unit tests. Place them under `test/sql/` in the appropriate subdirectory.

Test file format:
```
# name: test/sql/types/test_example.test
# description: Test something specific
# group: [types]

statement ok
CREATE TABLE t1 (a INTEGER, b VARCHAR);

statement ok
INSERT INTO t1 VALUES (1, 'hello'), (2, 'world');

query IT
SELECT * FROM t1 ORDER BY a
----
1	hello
2	world

statement error
SELECT * FROM nonexistent
----
Catalog Error
```

Key directives:
- `statement ok` / `statement error` — SQL that should succeed/fail
- `query <types>` — Query with result types: `I`=integer, `T`=text, `R`=real, `D`=double
- `----` separates expected output; use `<REGEX>:` prefix for regex matching
- Mark slow tests with `.test_slow` file extension

## Code Formatting

```bash
make format-fix       # Auto-format (required before commits)
make format-check     # Check without fixing
make tidy-check       # Run clang-tidy analysis
```

Requires: `python3 -m pip install clang-format==11.0.1`

## Architecture

### Source layout

All source is under `src/`, headers mirror the structure at `src/include/duckdb/`.

| Directory | Purpose |
|-----------|---------|
| `src/parser/` | SQL parser (transforms SQL text to parse tree) |
| `src/planner/` | Logical planner (parse tree to logical plan) |
| `src/optimizer/` | Query optimizer (logical plan transformations) |
| `src/execution/` | Physical execution operators |
| `src/catalog/` | Database catalog (schemas, tables, functions) |
| `src/storage/` | Storage engine, buffer management, persistence |
| `src/function/` | Built-in function implementations |
| `src/common/` | Shared utilities, types, data structures |
| `src/main/` | Entry points: Database, Connection, ClientContext |
| `src/parallel/` | Parallelism and pipeline execution |
| `src/transaction/` | Transaction management |

### Query pipeline

SQL text → **Parser** → parse tree → **Planner** → logical plan → **Optimizer** → optimized plan → **Execution** → physical operators → results

### Extension system

Extensions live in `extension/`. In-tree extensions are built with DuckDB; out-of-tree extensions can be loaded from GitHub repos or local paths via `extension_config_local.cmake`:

```cmake
duckdb_extension_load(my_ext SOURCE_DIR /path/to/extension)
duckdb_extension_load(remote_ext GIT_URL https://github.com/org/ext GIT_TAG main)
```

## C++ Conventions

- **Namespace**: All code must be in `namespace duckdb { ... }`
- **Types**: CamelCase (`BaseColumn`), **Variables**: snake_case (`chunk_size`), **Functions**: CamelCase (`GetChunk`)
- **Use `idx_t`** instead of `size_t` for indices and counts
- **Use `unique_ptr`** over `shared_ptr`; no raw `malloc`
- **Use `const`** references for non-trivial function parameters
- **Use `D_ASSERT`** for internal invariants (never triggered by user input)
- **No `using namespace std`**; no global state unless absolutely necessary
- **Indentation**: tabs (width 4), max 120 columns
- **Exceptions**: only for terminal query errors (parse errors, missing table). Use return values for recoverable errors.
- **Class layout**: public constructor → public variables → public methods → private methods → private variables

## Code Generation

```bash
make generate-files       # Regenerate C API, functions, settings, serialization
make generate-files-deps  # Install generation dependencies first
```

Key generation scripts in `scripts/`: `generate_functions.py`, `generate_serialization.py`, `generate_enums.py`, `generate_c_api.py`.

## Important Policies

- **AI-generated PRs**: The project does not accept PRs generated by LLMs. Use Claude Code for local development assistance only.
- **Test coverage**: Test with multiple types (numerics, strings, nested), test error cases, aim for full path coverage in fast unit tests.
