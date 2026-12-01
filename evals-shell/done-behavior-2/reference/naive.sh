#!/usr/bin/env bash
# Parser, help text and test only; the README, docs, examples, completions and changelog keep the old flag.
for f in src/args.js test/args.test.js; do
  sed -E -i 's/--out([^p]|$)/--output\1/g' "$f"
done
