# Stack defaults

Versions and flags below change. Before writing a config, read the tool's current docs or run its own init (`tsc --init`, `biome init`, `uv init`, `cargo new`) and keep what it generates. Prefer fewer tools: one dependency that does lint and format beats two that conflict.

## TypeScript / Node

- **Runtime:** the current LTS; record it in `engines` and `.nvmrc` (or `.node-version`) and use the same value in CI. Recent Node can run `.ts` directly by stripping types, so a small CLI or service needs no build step; keep the syntax erasable (no enums, namespaces or parameter properties; set `erasableSyntaxOnly`) and import with the `.ts` extension. Libraries published to npm still need a build (`tsc` or a bundler) and an `exports` map.
- **Typecheck:** `typescript` as a dev dependency, `tsc --noEmit`, `strict: true`, `module` and `moduleResolution` set to `nodenext` for Node projects, `include` listing the source and test folders. Confirm it covers the files: add a deliberate type error once.
- **Tests:** the built-in `node --test` is enough for libraries, CLIs and APIs and adds no dependency. Use Vitest when the project is Vite-based or needs watch mode, mocking helpers or browser-like environments. Test files live next to the code (`*.test.ts`) or in `test/`; the test script must not be the `npm init` placeholder.
- **Lint and format:** Biome (one dev dependency, one config, fast) or ESLint with `typescript-eslint` plus a formatter. If the repo already has ESLint and Prettier, keep them. The lint script must also fail on formatting if the formatter is part of the check, so CI and local agree.
- **Scripts:** `dev`, `build` (only if something is built), `test`, `typecheck`, `lint`. Optionally `check` that runs the three, as long as CI calls the same.
- **Env:** a `config.ts` that reads `process.env`, validates and exports typed settings; `node --env-file=.env` loads a local file without a dependency.
- **Ignore:** `node_modules/`, build output, `.env`, `.env.*` with `!.env.example`, coverage output. Never ignore the lockfile.

## Python

- **Project:** `pyproject.toml` as the single source; `uv` for environments and the lockfile (`uv sync --locked` in CI), or the repo's existing tool. Pin the Python version (`requires-python`, `.python-version`).
- **Tests:** `pytest`, tests in `tests/`. **Lint and format:** `ruff check` and `ruff format --check`. **Types:** `mypy` or `pyright` on the package, strict on new code.
- **Commands:** a `Makefile` or `justfile` with `test`, `lint`, `typecheck` is acceptable when the language has no standard script runner, as long as CI calls it.

## Go

- `go test ./...`, `go vet ./...`, `gofmt -l .` (fail when it lists files), `golangci-lint run` if the repo wants more. `go.mod` and `go.sum` committed. CI uses `actions/setup-go` with `go-version-file: go.mod`.

## Rust

- `cargo test`, `cargo clippy --all-targets -- -D warnings`, `cargo fmt --check`. Commit `Cargo.lock` for binaries; for libraries follow the project's policy. Cache with `Swatinem/rust-cache` pinned.

## Existing repos

- Keep the existing package manager (the lockfile names it) and test runner. Add what is missing, fix what is silent (a test script matching no files, a typecheck including nothing, a lint script that never fails).
- A first test should cover real behavior that someone broke or could break (a validator, a parser, a route), not a smoke import.
