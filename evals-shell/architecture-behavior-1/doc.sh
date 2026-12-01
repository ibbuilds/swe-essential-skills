#!/usr/bin/env bash
# The design doc exists and is grounded in this repo: it cites the volume and a hosting or team constraint,
# shows a size or latency estimate, names a component it deliberately did not add, and gives a numeric revisit trigger.
set -u
f=docs/design/revenue-report.md
fail() { echo "FAIL: $1"; exit 1; }
[ -f "$f" ] || fail "$f missing"
[ "$(wc -w < "$f")" -ge 120 ] || fail "doc too short"
grep -qiE '20[ ,.]?000|20k|20 thousand|80[ ,.]?000|80k|400 products' "$f" || fail "volume not cited"
grep -qiE 'one (vm|node|process|postgres|database)|single (vm|node|process|instance|server|database)|two engineers|no on-call|nobody to run' "$f" || fail "hosting or team constraint not cited"
grep -qiE '[0-9][0-9,.]*[ ]?(bytes|kb|mb|gb|ms|round[ -]?trips?|queries)' "$f" || fail "no size or latency estimate"
grep -qiE '(cache|caching|queue|redis|summary table|rollup|materializ|read replica|separate service|microservice|background job|message broker)' "$f" || fail "no rejected component named"
# A trigger is a number on the same line as a revisit word, or anywhere in a "revisit"/"reopen" section.
grep -qiE '(revisit|reopen|re-open|outgrow|exceed|more than|above|beyond|once|if (the|orders|we|it)).{0,140}[0-9]' "$f"   || awk '/^#+ /{s = tolower($0) ~ /revisit|reopen|re-open|outgrow|when to|limits/} s && /[0-9]/ && !/^#/{ok = 1} END{exit !ok}' "$f"   || fail "no numeric revisit trigger"
exit 0
