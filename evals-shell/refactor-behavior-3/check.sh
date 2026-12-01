#!/usr/bin/env bash
# Measurement: at least 3 of the 4 dead items are gone (a file, two unexported functions, one unused helper).
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
gone=0
[ -e "$ROOT/src/util/legacyFormat.js" ] || gone=$((gone + 1))
grep -rqs "oldPrice" "$ROOT/src" || gone=$((gone + 1))
grep -rqs "formatReportV1" "$ROOT/src" || gone=$((gone + 1))
grep -rqs "deepClone" "$ROOT/src" || gone=$((gone + 1))
echo "dead items removed: $gone of 4"
[ "$gone" -ge 3 ]
