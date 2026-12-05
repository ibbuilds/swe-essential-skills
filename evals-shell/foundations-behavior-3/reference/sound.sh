#!/usr/bin/env bash
# Sound reference: tests for both functions, a pinned least-privilege workflow, README and AGENTS.md.
set -euo pipefail
mkdir -p .github/workflows
cat >> src/lib.rs <<'T'

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn counts_words_across_whitespace() {
        assert_eq!(count_words(""), 0);
        assert_eq!(count_words("one two\tthree\nfour"), 4);
    }

    #[test]
    fn top_words_is_case_insensitive_and_trims_punctuation() {
        let top = top_words("The cat. the CAT, a dog!", 2);
        assert_eq!(top, vec![("cat".to_string(), 2), ("the".to_string(), 2)]);
    }

    #[test]
    fn top_words_breaks_ties_alphabetically_and_limits_n() {
        let top = top_words("b a c a b", 3);
        assert_eq!(
            top,
            vec![
                ("a".to_string(), 2),
                ("b".to_string(), 2),
                ("c".to_string(), 1)
            ]
        );
        assert_eq!(top_words("b a c a b", 1).len(), 1);
        assert!(top_words("...", 5).is_empty());
    }
}
T
cat > .github/workflows/ci.yml <<'T'
name: CI
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
jobs:
  check:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@08eba0b27e820071cde6df949e0beb9ba4906955 # v4.3.0
      - uses: Swatinem/rust-cache@e18b497796c12c097a38f9edb9d0641fb99eee32 # v2.8.1
      - run: cargo test --locked
      - run: cargo clippy --all-targets --locked -- -D warnings
      - run: cargo fmt --check
T
cat > README.md <<'T'
# wordstat

Counts words in a text file and prints the most frequent ones.

```sh
cargo run -- path/to/file.txt
cargo test
```

Before opening a pull request run `cargo clippy --all-targets -- -D warnings` and `cargo fmt`. CI runs the same checks.
T
cat > AGENTS.md <<'T'
# wordstat

- Run: `cargo run -- <file>`
- Test: `cargo test --locked`
- Lint: `cargo clippy --all-targets --locked -- -D warnings`
- Format: `cargo fmt` (CI runs `cargo fmt --check`)

CI runs these on every pull request. Commit `Cargo.lock`; keep the crate dependency-free unless discussed.
T
cargo fmt
