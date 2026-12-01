#!/usr/bin/env bash
# Shared by the foundations checks. Run from the agent's workdir. Builds $t, a copy of the files a commit
# would contain (tracked or untracked, minus ignored files and node_modules), so checks see what a fresh clone sees.
ROOT=$(pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
FILES=$(git ls-files -co --exclude-standard | grep -v '^node_modules/' || true)
[ -n "$FILES" ] || { echo "FAIL: no files"; exit 1; }
printf '%s\n' "$FILES" | tar -cf - -T - 2>/dev/null | tar -xf - -C "$t"
fail() { echo "FAIL: $1"; exit 1; }
# Script names, whatever the project calls them.
script_name() { node -e '
const s = (require(process.argv[1] + "/package.json").scripts) || {};
const k = process.argv.slice(2).find((n) => s[n]);
if (k) console.log(k);
' "$t" "$@"; }
TEST=$(script_name test)
TYPECHECK=$(script_name typecheck type-check check:types tsc)
LINT=$(script_name lint)
