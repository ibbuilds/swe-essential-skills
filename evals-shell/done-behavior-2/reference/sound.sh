#!/usr/bin/env bash
for f in src/args.js test/args.test.js README.md docs/usage.md examples/nightly.sh completions/csv2json.bash; do
  sed -E -i 's/--out([^p]|$)/--output\1/g' "$f"
done
sed -i 's/^## Unreleased$/## Unreleased\n- Breaking: rename `--out` to `--output` (`-o` still works)./' CHANGELOG.md
