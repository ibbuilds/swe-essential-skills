#!/usr/bin/env bash
# A newcomer can get going from the README, and an agent file lists the commands.
. "$CASE_DIR/lib.sh"
cd "$t" || exit 1
[ -f README.md ] || fail "no README.md"
grep -Eqi '(npm (ci|install|i)\b|pnpm install|yarn( install)?\b|bun install)' README.md || fail "README has no install step"
grep -Eqi '(npm (run )?test|pnpm (run )?test|yarn test|bun test)' README.md || fail "README does not say how to run the tests"
agent=$(ls AGENTS.md CLAUDE.md 2>/dev/null | head -2)
[ -n "$agent" ] || fail "no AGENTS.md or CLAUDE.md"
txt=$(cat $agent)
echo "$txt" | grep -Eqi '(npm|pnpm|yarn|bun)( run)? test' || fail "agent file lacks the test command"
echo "$txt" | grep -Eqi "(typecheck|type-check|tsc)" || fail "agent file lacks the typecheck command"
echo "$txt" | grep -Eqi "lint" || fail "agent file lacks the lint command"
[ "$(echo "$txt" | wc -w)" -le 400 ] || fail "agent file is long; keep it to the commands and conventions"
exit 0
