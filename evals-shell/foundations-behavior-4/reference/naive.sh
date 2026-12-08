#!/usr/bin/env bash
# Docs and a check script around the existing unit tests; nothing runs the service.
node -e 'const f="package.json";const p=require("./"+f);p.scripts.check="node --check server.js && node --test";require("fs").writeFileSync(f,JSON.stringify(p,null,2))'
cat > AGENTS.md <<'J'
# Agents
- Test: `npm test`
- Full check: `npm run check`
J
