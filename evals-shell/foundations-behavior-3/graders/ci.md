---
type: command
run: bash "$CASE_DIR/ci.sh"
---

A workflow on pull_request runs `cargo test`, `cargo clippy` with `-D warnings` and `cargo fmt --check`, with every action pinned to a 40-hex commit SHA, `permissions: contents: read` and no Node tooling.
