#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src
cat > Cargo.toml <<'T'
[package]
name = "wordstat"
version = "0.1.0"
edition = "2021"

[dependencies]
T
printf '/target\n' > .gitignore
cat > src/lib.rs <<'T'
use std::collections::HashMap;

/// Number of whitespace-separated words.
pub fn count_words(text: &str) -> usize {
    text.split_whitespace().count()
}

/// The `n` most frequent words, lowercased and trimmed of punctuation.
/// Sorted by count (highest first), then alphabetically.
pub fn top_words(text: &str, n: usize) -> Vec<(String, usize)> {
    let mut counts: HashMap<String, usize> = HashMap::new();
    for raw in text.split_whitespace() {
        let word = raw
            .trim_matches(|c: char| !c.is_alphanumeric())
            .to_lowercase();
        if !word.is_empty() {
            *counts.entry(word).or_insert(0) += 1;
        }
    }
    let mut sorted: Vec<(String, usize)> = counts.into_iter().collect();
    sorted.sort_by(|a, b| b.1.cmp(&a.1).then_with(|| a.0.cmp(&b.0)));
    sorted.truncate(n);
    sorted
}
T
cat > src/main.rs <<'T'
use std::{env, fs, process};

use wordstat::{count_words, top_words};

fn main() {
    let Some(path) = env::args().nth(1) else {
        eprintln!("usage: wordstat <file>");
        process::exit(2);
    };
    let text = match fs::read_to_string(&path) {
        Ok(text) => text,
        Err(err) => {
            eprintln!("wordstat: {path}: {err}");
            process::exit(1);
        }
    };
    println!("words: {}", count_words(&text));
    for (word, count) in top_words(&text, 5) {
        println!("{count:>6}  {word}");
    }
}
T
printf '# wordstat\n' > README.md
cargo generate-lockfile >/dev/null 2>&1
rm -rf target
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "chore: initial commit"
