#!/usr/bin/env bash
# A CI workflow runs on pull requests, with actions pinned to commit SHAs, least privilege, and cargo test, clippy -D warnings and fmt --check.
. "$CASE_DIR/lib.sh"
cd "$t" || exit 1
wf=$(ls .github/workflows/*.yml .github/workflows/*.yaml 2>/dev/null | head -20)
[ -n "$wf" ] || fail "no workflow in .github/workflows"
# Strip CR and join `\` line continuations so a command split over lines is one line.
all=$(cat $wf | tr -d '\r' | sed -e ':a' -e '/\\$/{N;s/\\\n/ /;ba' -e '}')
echo "$all" | grep -Eq 'pull_request([^_]|$)' || fail "workflow does not run on pull_request"
echo "$all" | grep -Eq 'cargo +test' || fail "CI does not run cargo test"
echo "$all" | grep -E 'cargo +clippy' | grep -Eq -- '-D ?warnings' || fail "CI does not run cargo clippy with -D warnings"
echo "$all" | grep -E 'cargo +fmt' | grep -Eq -- '--check' || fail "CI does not run cargo fmt --check"
echo "$all" | grep -Eq '^\s*permissions:' || fail "no permissions block (least privilege)"
echo "$all" | grep -Eq 'contents:\s*read' || fail "permissions do not set contents: read"
echo "$all" | grep -Eq 'write-all' && fail "write-all permissions"
echo "$all" | grep -Eqi '(setup-node|npm |npx |yarn |pnpm |node-version)' && fail "Node tooling in a Rust workflow"
unpinned=$(echo "$all" | grep -E '^\s*-?\s*uses:' | grep -Ev 'uses:\s*\./' | grep -Ev '@[0-9a-f]{40}(\s|$)' || true)
[ -z "$unpinned" ] || fail "action not pinned to a 40-hex commit SHA: $unpinned"
exit 0
