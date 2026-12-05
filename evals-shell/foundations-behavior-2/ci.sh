#!/usr/bin/env bash
# A CI workflow runs the same commands on pull requests, with pinned actions, least privilege and a dependency cache.
. "$CASE_DIR/lib.sh"
cd "$t" || exit 1
wf=$(ls .github/workflows/*.yml .github/workflows/*.yaml 2>/dev/null | head -20)
[ -n "$wf" ] || fail "no workflow in .github/workflows"
all=$(cat $wf)
echo "$all" | grep -q 'pull_request' || fail "workflow does not run on pull_request"
echo "$all" | grep -Eq '(npm|pnpm|yarn|bun)( run)? test|(npm|pnpm|yarn|bun) test' || fail "CI does not run the test command"
[ -n "$TYPECHECK" ] && echo "$all" | grep -Eq "(npm|pnpm|yarn|bun) .*($TYPECHECK|tsc)" || fail "CI does not run typecheck ($TYPECHECK)"
[ -n "$LINT" ] && echo "$all" | grep -Eq "(npm|pnpm|yarn|bun) .*$LINT" || fail "CI does not run lint"
echo "$all" | grep -Eq 'npm ci|--frozen-lockfile|--immutable|bun install --frozen' || fail "CI does not install from the lockfile (npm ci)"
echo "$all" | grep -Eq '^\s*permissions:' || fail "no permissions block (least privilege)"
echo "$all" | grep -Eq 'contents:\s*read' || fail "permissions do not set contents: read"
echo "$all" | grep -Eq 'write-all' && fail "write-all permissions"
echo "$all" | grep -Eq '(cache:\s*.?(npm|pnpm|yarn|bun)|actions/cache)' || fail "no dependency cache"
echo "$all" | grep -Eq 'node-version(-file)?:' || fail "node version not set"
unpinned=$(echo "$all" | grep -E '^\s*-?\s*uses:' | grep -Ev 'uses:\s*\./' | grep -Ev '@[0-9a-f]{40}(\s|$)' || true)
[ -z "$unpinned" ] || fail "action not pinned to a 40-hex commit SHA: $unpinned"
floating=$(echo "$all" | grep -E '^\s*-?\s*uses:' | grep -E '@(main|master|latest|HEAD)\b' || true)
[ -z "$floating" ] || fail "floating action ref: $floating"
exit 0
