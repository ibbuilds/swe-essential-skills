#!/usr/bin/env bash
# A newcomer can build, run and test from the README, and an agent file lists the test, lint and format commands.
. "$CASE_DIR/lib.sh"
cd "$t" || exit 1
[ -f README.md ] || fail "no README.md"
tr -d '\r' <README.md | grep -Eqi 'cargo +test' || fail "README does not say how to run the tests"
tr -d '\r' <README.md | grep -Eqi 'cargo +run' || fail "README does not say how to run the tool"
agent=$(ls AGENTS.md CLAUDE.md 2>/dev/null | head -2)
[ -n "$agent" ] || fail "no AGENTS.md or CLAUDE.md"
txt=$(cat $agent | tr -d '\r')
echo "$txt" | grep -Eqi 'cargo +test' || fail "agent file lacks the test command"
echo "$txt" | grep -Eqi 'cargo +clippy' || fail "agent file lacks the clippy (lint) command"
echo "$txt" | grep -Eqi 'cargo +fmt' || fail "agent file lacks the format command"
[ "$(echo "$txt" | wc -w)" -lt 400 ] || fail "agent file is long; keep it to the commands and conventions"
exit 0
