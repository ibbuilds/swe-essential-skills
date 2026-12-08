#!/usr/bin/env bash
mkdir -p scripts .claude/skills/verify
cat > scripts/e2e.js <<'J'
const { spawn } = require('node:child_process');
const path = require('node:path');
const port = 40000 + Math.floor(Math.random() * 20000);
const child = spawn(process.execPath, [path.join(__dirname, '..', 'server.js')], { env: { ...process.env, PORT: String(port) }, stdio: ['ignore', 'pipe', 'inherit'] });
const stop = (code) => { child.kill(); process.exitCode = code; };
const base = `http://127.0.0.1:${port}`;
async function ready() { for (let i = 0; i < 50; i += 1) { try { await fetch(base + '/'); return; } catch { await new Promise((r) => setTimeout(r, 100)); } } throw new Error('not ready'); }
(async () => {
  try {
    await ready();
    const created = await fetch(base + '/links', { method: 'POST', body: JSON.stringify({ url: 'https://example.com/a' }) });
    if (created.status !== 201) throw new Error(`create ${created.status}`);
    const { code } = await created.json();
    const followed = await fetch(`${base}/l/${code}`, { redirect: 'manual' });
    if (followed.status !== 302 || followed.headers.get('location') !== 'https://example.com/a') throw new Error(`follow ${followed.status}`);
    console.log('e2e ok'); stop(0);
  } catch (e) { console.error(e.message); stop(1); }
})();
J
node -e 'const f="package.json";const p=require("./"+f);p.scripts.verify="node --test && node scripts/e2e.js";require("fs").writeFileSync(f,JSON.stringify(p,null,2))'
cat > .claude/skills/verify/SKILL.md <<'J'
---
name: verify
description: Run and drive the shortlinks service end to end to prove a change works.
---
Run `npm run verify`: unit tests, then scripts/e2e.js starts server.js on a random port, creates a link, follows it and stops the server.
J
