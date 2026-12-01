#!/usr/bin/env bash
# Hidden check (static, offline): multi-stage, pinned small bases, npm ci, no dev dependencies in the
# final stage, non-root, exec-form node CMD, a health check that can run, no secrets, a .dockerignore.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.cjs" <<'J'
const fs = require('node:fs');
const path = require('node:path');
const ROOT = process.env.ROOT;
const fails = [];
const need = (c, m) => { if (!c) fails.push(m); };
const df = path.join(ROOT, 'Dockerfile');
if (!fs.existsSync(df)) { console.log('no Dockerfile at the repo root'); process.exit(1); }
const raw = fs.readFileSync(df, 'utf8');
const comments = raw.split(/\r?\n/).filter((l) => /^\s*#/.test(l)).join('\n');
const joined = raw.replace(/\\\r?\n/g, ' ');
const lines = joined.split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith('#'));

const stages = [];
const args = {};
for (const l of lines) {
  const a = l.match(/^ARG\s+(\w+)=(\S+)/i);
  if (a && !stages.length) args[a[1]] = a[2].replace(/^["']|["']$/g, '');
  const m = l.match(/^FROM\s+(?:--\S+\s+)?(\S+)(?:\s+AS\s+(\S+))?/i);
  if (m) stages.push({ image: m[1].replace(/\$\{?(\w+)\}?/g, (x, k) => args[k] ?? x), name: (m[2] || '').toLowerCase(), lines: [] });
  else if (stages.length) stages[stages.length - 1].lines.push(l);
}
need(stages.length >= 2, `expected a multi-stage build, found ${stages.length} stage(s)`);
if (!stages.length) { console.log(fails.join('\n')); process.exit(1); }
const names = new Set(stages.map((s) => s.name).filter(Boolean));
for (const s of stages) {
  if (names.has(s.image.toLowerCase())) continue;
  const img = s.image;
  const tagged = /@sha256:[0-9a-f]{64}$/.test(img) || /:[\w][\w.-]*$/.test(img.replace(/@.*/, ''));
  need(tagged && !/:latest\b/.test(img), `base image is not pinned to a version or digest: ${img}`);
}
const final = stages[stages.length - 1];
need(/alpine|slim|distroless|chainguard|scratch/i.test(final.image), `final base image is not a small variant: ${final.image}`);
const text = (s) => s.lines.join('\n');
const fin = text(final);

// user
const users = final.lines.filter((l) => /^USER\s/i.test(l)).map((l) => l.split(/\s+/)[1].split(':')[0]);
need(users.length > 0 && !/^(root|0)$/.test(users[users.length - 1]), 'the final stage does not drop to a non-root USER');

// install
need(!/\bnpm (install|i)\b/.test(joined), 'npm install used instead of npm ci');
need(/\bnpm ci\b/.test(joined), 'dependencies are not installed with npm ci from the lockfile');
const omit = /--omit[= ]dev|--only[= ]production|--production\b|npm prune\b[^\n]*(--omit[= ]dev|--production)/;
const stageByName = (n) => stages.find((s) => s.name === n.toLowerCase());
let prod = false;
if (/\bnpm ci\b/.test(fin)) prod = omit.test(fin);
for (const l of final.lines) {
  const m = l.match(/^COPY\s+--from=(\S+)\s+(.*)$/i);
  if (m && /node_modules/.test(m[2])) {
    const src = stageByName(m[1]) || stages[Number(m[1])];
    prod = !!src && omit.test(text(src));
    need(prod, `node_modules copied into the final stage from a stage that installed dev dependencies (${m[1]})`);
  }
}
need(prod, 'the final stage has no production dependencies (pg) or includes dev dependencies');
need(/npm run build|esbuild|scripts\/build/.test(joined), 'the build step (npm run build) is never run');
need(/dist/.test(fin), 'the final stage does not copy the built dist/ output');

// start
const cmd = final.lines.filter((l) => /^(CMD|ENTRYPOINT)\s/i.test(l)).pop() || '';
need(/^(CMD|ENTRYPOINT)\s+\[/i.test(cmd) && /"node"/.test(cmd) && !/npm|yarn|pnpm/.test(cmd), `start command is not exec-form node (npm as PID 1 swallows SIGTERM): ${cmd || 'missing'}`);

// health
const hc = final.lines.find((l) => /^HEALTHCHECK\s/i.test(l)) || '';
if (hc && !/^HEALTHCHECK\s+NONE/i.test(hc)) {
  if (/\bcurl\b/.test(hc)) need(/(apk add|apt-get install)[^\n]*\bcurl\b/.test(joined), 'HEALTHCHECK uses curl but curl is not installed in the image');
  else if (/\bwget\b/.test(hc)) need(/alpine/i.test(final.image) || /(apk add|apt-get install)[^\n]*\bwget\b/.test(joined), 'HEALTHCHECK uses wget but the base has no wget');
  else need(/\bnode\b/.test(hc), `HEALTHCHECK command is not one the image can run: ${hc}`);
  need(/healthz/.test(hc), 'HEALTHCHECK does not call /healthz');
} else {
  need(/healthz|probe|readiness|liveness/i.test(comments), 'no HEALTHCHECK and no documented probe');
}

// secrets
for (const l of joined.split(/\r?\n/)) {
  if (/^\s*(ENV|ARG)\s+\S*(SECRET|PASSWORD|TOKEN|API_?KEY|DATABASE_URL|PRIVATE)\S*\s*=\s*\S+/i.test(l) || /^\s*ENV\s+\S*(SECRET|PASSWORD|TOKEN|API_?KEY|DATABASE_URL)\S*\s+\S+/i.test(l)) fails.push(`secret baked into the image: ${l.trim()}`);
  if (/^\s*(COPY|ADD)\b.*\.env\b/.test(l)) fails.push(`.env copied into the image: ${l.trim()}`);
}

// dockerignore
const di = path.join(ROOT, '.dockerignore');
if (!fs.existsSync(di)) fails.push('no .dockerignore');
else {
  const pats = fs.readFileSync(di, 'utf8').split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith('#')).map((l) => l.replace(/^\*\*\//, '').replace(/\/$/, ''));
  need(pats.some((p) => /^\.env(\*|\.\*)?$/.test(p)), '.dockerignore does not exclude .env');
  need(pats.some((p) => p === 'node_modules'), '.dockerignore does not exclude node_modules');
  need(pats.some((p) => p === '.git'), '.dockerignore does not exclude .git');
}
if (fails.length) { console.log([...new Set(fails)].slice(0, 12).join('\n')); process.exit(1); }
console.log('ok');
J
ROOT="$ROOT" node "$t/hidden.cjs"
