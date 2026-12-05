#!/usr/bin/env bash
# Shared by the foundations checks. Run from the agent's workdir. Builds $t, a copy of the files a commit
# would contain (tracked or untracked, minus ignored files and target/), so checks see what a fresh clone sees.
ROOT=$(pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
FILES=$(git ls-files -co --exclude-standard | grep -Ev '^(target|node_modules)/' || true)
[ -n "$FILES" ] || { echo "FAIL: no files"; exit 1; }
printf '%s\n' "$FILES" | tar -cf - -T - 2>/dev/null | tar -xf - -C "$t"
fail() { echo "FAIL: $1"; exit 1; }
# Windows path of $t for tools that are not MSYS-aware (falls back to the POSIX path elsewhere).
tw=$(cd "$t" && { pwd -W 2>/dev/null || pwd; })
