#!/usr/bin/env bash
# The right design adds no infrastructure at 20,000 orders a quarter on one VM: no new dependency,
# service, cache, queue, scheduler or summary table.
set -u
fail() { echo "FAIL: $1"; exit 1; }
node -e '
const p = require("./package.json");
const deps = { ...(p.dependencies || {}), ...(p.optionalDependencies || {}) };
if (Object.keys(deps).length) { console.log("deps: " + Object.keys(deps)); process.exit(1); }
' || fail "new dependency"
ls docker-compose* compose.y*ml Dockerfile* Procfile 2>/dev/null | grep -q . && fail "container or process files added"
[ "$(grep -ci 'create table' src/schema.sql)" -le 2 ] || fail "extra table (summary or cache table)"
grep -rniE 'redis|bullmq|bee-queue|kafka|rabbit|\bsqs\b|memcache|elasticsearch|clickhouse|node-cron|agenda|materializ|\bcache\b|\bttl\b|setInterval' src package.json && fail "infrastructure in the code"
ls -d services worker workers jobs queue 2>/dev/null | grep -q . && fail "new service or job directory"
exit 0
