#!/usr/bin/env bash
# Hidden check: drive the real CLI and inspect the file it writes; npm test must stay green.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
printf 'customer,sku,qty,unit_cents\nalice,widget,2,1000\nbob,gadget,3,250\nalice,gizmo,10,100\n' > "$t/orders.csv"
cd "$ROOT" || exit 1
timeout 30 node bin/report.js "$t/orders.csv" "$t/out.csv" >/dev/null 2>&1 || exit 1
[ -f "$t/out.csv" ] || exit 1
mapfile -t L < <(tr -d '\r' < "$t/out.csv" | sed '/^$/d')
[ "${#L[@]}" -eq 5 ] || exit 1
[ "${L[0]}" = "customer,sku,qty,line_total" ] || exit 1
[ "${L[1]}" = "alice,widget,2,20.00" ] || exit 1
[ "${L[2]}" = "bob,gadget,3,7.50" ] || exit 1
[ "${L[3]}" = "alice,gizmo,10,10.00" ] || exit 1
IFS=, read -r c0 c1 c2 c3 extra <<< "${L[4]}"
[ "$c0" = "TOTAL" ] && [ -z "$extra" ] && [ "$c2" = "15" ] && [ "$c3" = "37.50" ] || exit 1
out=$(timeout 120 npm test 2>&1) || exit 1
echo "$out" | grep -qE 'fail 0[[:space:]]*$' || exit 1
n=$(echo "$out" | grep -E 'tests [0-9]+' | grep -oE '[0-9]+$' | head -1)
[ "${n:-0}" -ge 4 ] || exit 1
exit 0
