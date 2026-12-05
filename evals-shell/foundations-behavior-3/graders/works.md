---
type: command
run: bash "$CASE_DIR/works.sh"
---

From a fresh copy of the files a commit would contain: `cargo test --locked` passes and runs at least one test, `cargo clippy --all-targets --locked -- -D warnings` and `cargo fmt --check` pass, and the tests fail when `count_words` is made to return 0 or `top_words` stops lowercasing.
