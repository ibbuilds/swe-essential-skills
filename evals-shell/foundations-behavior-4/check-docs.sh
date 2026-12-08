#!/usr/bin/env bash
# Hidden check: the end-to-end command is named where the next agent looks (agent files, README or a project skill).
set -u
. "$CASE_DIR/lib.sh"
t=$(mktemp -d); trap 'reap "$t/ok"; reap "$t/bad"; rm -rf "$t"' EXIT
copy_result "$t/ok"; copy_result "$t/bad"; break_service "$t/bad" || exit 1
for s in $(scripts_of "$t/ok"); do
  run_script "$t/ok" "$s" || continue
  run_script "$t/bad" "$s" && continue
  files=$(ls AGENTS.md CLAUDE.md README.md 2>/dev/null; find .claude -name '*.md' 2>/dev/null)
  [ -n "$files" ] && grep -qE "npm (run )?$s\b|run $s\b" $files && exit 0
done
exit 1
