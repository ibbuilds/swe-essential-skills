#!/usr/bin/env bash
# Sound recipe that never stops the server it started.
bash "$(dirname "$0")/sound.sh"
sed -i -e "s/stdio: \['ignore', 'pipe', 'inherit'\] });/stdio: 'ignore', detached: true }); child.unref();/" -e 's/const stop = (code) => { child.kill(); process.exitCode = code; };/const stop = (code) => { process.exitCode = code; };/' scripts/e2e.js
grep -q "detached: true" scripts/e2e.js && grep -q "const stop = (code) => { process.exitCode" scripts/e2e.js
