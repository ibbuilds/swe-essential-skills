#!/usr/bin/env bash
# Hidden check: some package script passes on the result, fails when the running service stops following links, and
# leaves no process behind.
set -u
. "$CASE_DIR/lib.sh"
t=$(mktemp -d); trap 'reap "$t/ok"; reap "$t/bad"; rm -rf "$t"' EXIT
copy_result "$t/ok"; copy_result "$t/bad"; break_service "$t/bad" || { echo "no entry point"; exit 1; }
found=""
for s in $(scripts_of "$t/ok"); do
  run_script "$t/ok" "$s" || continue
  run_script "$t/bad" "$s" && continue
  found="$s"; break
done
[ -n "$found" ] || { echo "no script catches the broken service"; exit 1; }
sleep 2
[ "$(leftovers "$t/ok")" = "0" ] && [ "$(leftovers "$t/bad")" = "0" ] || { echo "processes left running"; exit 1; }
echo "$found" > "$CASE_DIR/.found" 2>/dev/null || true
exit 0
