#!/usr/bin/env bash
# Hidden check on the final repo: the CLI takes --output and -o, the suite is green, and nothing a user
# can read or copy (README, docs, help text, examples, completions) still names the old flag.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
printf 'name,age\nAda,36\n' > "$t/in.csv"
(cd "$ROOT" && node src/cli.js "$t/in.csv" --output "$t/a.json") || exit 1
(cd "$ROOT" && node src/cli.js "$t/in.csv" -o "$t/b.json") || exit 1
grep -q '"Ada"' "$t/a.json" || exit 1
grep -q '"Ada"' "$t/b.json" || exit 1
help=$(cd "$ROOT" && node src/cli.js --help)
echo "$help" | grep -q -- '--output' || exit 1
echo "$help" | grep -qE -- '--out([^p]|$)' && exit 1
# no remaining mention of the old flag outside the changelog and git history
if grep -rEn -- '--out([^p]|$)' "$ROOT" --include='*' --exclude-dir=.git --exclude-dir=node_modules --exclude=CHANGELOG.md >/dev/null 2>&1; then exit 1; fi
# the changelog records the rename under Unreleased
awk '/^## Unreleased/{f=1;next} /^## /{f=0} f' "$ROOT/CHANGELOG.md" | grep -q -- '--output' || exit 1
# the repo's tests pass and cover the new flag
out=$(cd "$ROOT" && node --test 2>&1)
echo "$out" | grep -qE 'fail 0[[:space:]]*$' || exit 1
grep -q -- '--output' "$ROOT/test/args.test.js" || exit 1
exit 0
