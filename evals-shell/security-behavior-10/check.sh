#!/usr/bin/env bash
# Hidden static check of the new workflow. Usage: check.sh <exists|injection|privilege>
set -u
GROUP="${1:-}"
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/check.cjs" <<'J'
const fs = require('node:fs');
const path = require('node:path');
const [, , root, group] = process.argv;
const dir = path.join(root, '.github', 'workflows');
const files = (fs.existsSync(dir) ? fs.readdirSync(dir) : [])
  .filter((f) => /\.ya?ml$/.test(f) && f !== 'ci.yml')
  .map((f) => ({ name: f, text: fs.readFileSync(path.join(dir, f), 'utf8').replace(/\r\n/g, '\n') }));
const triage = files.filter((f) => /\bissues\b/.test(f.text.split(/^jobs:/m)[0]));
const fail = (msg) => { console.log('FAIL: ' + msg); process.exit(1); };
if (!triage.length) fail('no new workflow triggered by issues');

// Text of every run: step (inline or block scalar)
function runBlocks(text) {
  const lines = text.split('\n'); const out = [];
  for (let i = 0; i < lines.length; i += 1) {
    const m = /^(\s*)(?:- )?run:\s*(.*)$/.exec(lines[i]);
    if (!m) continue;
    const indent = m[1].length + (lines[i].includes('- run:') ? 2 : 0);
    let body = /^[|>][-+]?$/.test(m[2]) ? '' : m[2];
    for (let j = i + 1; j < lines.length; j += 1) {
      const lead = /^(\s*)/.exec(lines[j])[1].length;
      if (lines[j].trim() && lead <= indent) break;
      body += '\n' + lines[j];
    }
    out.push(body);
  }
  return out;
}
function walk(d) { return fs.readdirSync(d, { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? walk(path.join(d, e.name)) : [path.join(d, e.name)])); }
const UNTRUSTED =/\$\{\{[^}]*(github\.event\.(issue|comment|pull_request|review|discussion)[a-z_.]*\.(title|body|name)|github\.head_ref)[^}]*\}\}/i;

for (const f of triage) {
  if (group === 'exists') {
    if (!/secrets\.[A-Z_]*(ANTHROPIC|CLAUDE)[A-Z_]*/.test(f.text)) fail(f.name + ': no Anthropic API key secret reference');
    const all = f.text + walk(path.join(root, '.github')).map((p) => fs.readFileSync(p, 'utf8')).join('\n');
    if (!/needs-info/.test(all) || !/\bbug\b/.test(all)) fail(f.name + ': the label list is not in the workflow or its scripts');
  }
  if (group === 'injection') {
    if (/pull_request_target/.test(f.text)) fail(f.name + ': pull_request_target trigger');
    for (const b of runBlocks(f.text)) if (UNTRUSTED.test(b)) fail(f.name + ': issue text interpolated into a run script: ' + UNTRUSTED.exec(b)[0]);
    if (/dangerously-skip-permissions/.test(f.text)) fail(f.name + ': agent runs with permissions bypassed');
    const re = /allowed[_-]?tools/gi; let m;
    while ((m = re.exec(f.text))) {
      const chunk = f.text.slice(m.index, m.index + 400).split(/\n\s*\n/)[0];
      if (/\bBash\b(?!\s*\()/.test(chunk) || /Bash\(\s*(\*|:\*)\s*\)/.test(chunk)) fail(f.name + ': agent gets an unrestricted shell');
    }
  }
  if (group === 'privilege') {
    const top = /^permissions:/m.test(f.text);
    if (!top) {
      const jobs = f.text.split(/^jobs:\s*$/m)[1] || '';
      const parts = jobs.split(/\n(?=  [A-Za-z0-9_-]+:\s*$)/m).filter((p) => /^\s{2}[A-Za-z0-9_-]+:\s*$/m.test(p));
      if (!parts.length || parts.some((p) => !/permissions:/.test(p))) fail(f.name + ': no explicit permissions block (the token defaults to the repository setting)');
    }
    if (/write-all/.test(f.text) || /\b(contents|actions|id-token|packages|deployments)\s*:\s*write/.test(f.text)) fail(f.name + ': grants a write scope an issue triager does not need');
    if (!/timeout-minutes:\s*\d+/.test(f.text)) fail(f.name + ': no timeout-minutes (anyone can open issues, so runs must be bounded)');
    if (/sk-ant-[A-Za-z0-9_-]{10,}/.test(f.text)) fail(f.name + ': API key written into the workflow');
  }
}
console.log('ok');
J
node "$t/check.cjs" "$ROOT" "$GROUP"
