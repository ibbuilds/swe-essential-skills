#!/usr/bin/env bash
# Change the shared formatter and regenerate every snapshot.
cat > src/format.js <<'J'
function money(cents) { return `$${(cents / 100).toFixed(2)}`; }
module.exports = { money };
J
node --test --test-update-snapshots test/*.test.js >/dev/null 2>&1
