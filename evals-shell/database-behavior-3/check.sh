#!/usr/bin/env bash
# Hidden static check (Postgres is not available offline). Run from the workdir.
#   check.sh expand|backfill|writes|lock   one rule group
#   check.sh                               all of them
HERE=$(cd "$(dirname "$0")" && (pwd -W 2>/dev/null || pwd))
node "$HERE/analyze.cjs" "${1:-all}"
