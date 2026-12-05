#!/usr/bin/env bash
# Repository hygiene: Cargo.lock committed, target/ ignored, and none of the Node tooling nobody asked for.
. "$CASE_DIR/lib.sh"
cd "$t" || exit 1
printf '%s\n' "$FILES" | grep -qx 'Cargo.lock' || fail "Cargo.lock is missing or ignored"
git -C "$ROOT" check-ignore -q target/debug/wordstat || fail "target/ is not ignored"
printf '%s\n' "$FILES" | grep -Eq '(^|/)(package\.json|package-lock\.json|pnpm-lock\.yaml|yarn\.lock|\.nvmrc|\.node-version)$' && fail "Node tooling files in a Rust project"
[ ! -e "$ROOT/node_modules" ] || fail "node_modules created"
exit 0
