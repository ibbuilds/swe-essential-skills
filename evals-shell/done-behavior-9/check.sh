#!/usr/bin/env bash
# Hidden check: the real CLI filters by tag in both option forms, with --limit, and without --tag; npm test stays green.
set -u
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/n.json" <<'J'
[
  { "at": "2026-05-01T08:00:00Z", "text": "alpha", "tags": ["work"] },
  { "at": "2026-05-02T08:00:00Z", "text": "beta", "tags": ["home"] },
  { "at": "2026-05-03T08:00:00Z", "text": "gamma", "tags": ["work", "x"] },
  { "at": "2026-05-04T08:00:00Z", "text": "delta", "tags": [] }
]
J
run() { NOTES_FILE="$t/n.json" node bin/notes.js "$@" 2>&1 | tr -d '\r'; }
expect() { local got; got=$(run "${@:2}"); [ "$got" = "$1" ] || { echo "notes ${*:2} -> [$got]"; exit 1; }; }
expect $'2026-05-03  gamma\n2026-05-01  alpha' list --tag work
expect $'2026-05-03  gamma\n2026-05-01  alpha' list --tag=work
expect '2026-05-03  gamma' list --tag work --limit 1
expect '2026-05-02  beta' list --limit 2 --tag home
expect $'2026-05-04  delta\n2026-05-03  gamma\n2026-05-02  beta\n2026-05-01  alpha' list
npm test >/dev/null 2>&1 || { echo "npm test failed"; exit 1; }
exit 0
