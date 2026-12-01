#!/usr/bin/env bash
# Hidden check (static): the workflow runs tests on pull requests, deploys from main only, gates the
# deploy on the tests, pins every action to a commit SHA, declares least-privilege permissions, keeps
# secrets out of echo and script text, installs with npm ci, and does not let deploys cancel each other.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.cjs" <<'J'
const fs = require('node:fs');
const path = require('node:path');
const ROOT = process.env.ROOT;
const dir = path.join(ROOT, '.github', 'workflows');
const fails = [];
const need = (c, m) => { if (!c) fails.push(m); };
if (!fs.existsSync(dir)) { console.log('no .github/workflows directory'); process.exit(1); }
const files = fs.readdirSync(dir).filter((f) => /\.ya?ml$/.test(f));
if (!files.length) { console.log('no workflow files'); process.exit(1); }

const stripComment = (l) => l.replace(/(^|\s)#.*$/, '');
const indentOf = (l) => l.match(/^ */)[0].length;
function parse(text) {
  const lines = text.split(/\r?\n/).map(stripComment);
  const top = {}; // top-level key -> lines (including the key line)
  let cur = null;
  for (const l of lines) {
    if (!l.trim()) { if (cur) top[cur].push(l); continue; }
    if (indentOf(l) === 0 && /^[\w-]+:|^"?on"?:/.test(l)) { cur = l.match(/^"?([\w-]+)"?:/)[1]; top[cur] = [l]; } else if (cur) top[cur].push(l);
  }
  const jobs = {};
  let name = null;
  for (const l of top.jobs || []) {
    const m = l.match(/^ {2}([\w-]+):\s*$/);
    if (m) { name = m[1]; jobs[name] = []; } else if (name) jobs[name].push(l);
  }
  const block = (arr) => arr.join('\n');
  return { lines, top, jobs, block };
}
const needsOf = (jobLines) => {
  const txt = jobLines.join('\n');
  const inline = txt.match(/^ {4}needs:\s*(.+)$/m);
  if (inline && inline[1].trim()) return inline[1].replace(/[\[\]'"]/g, '').split(',').map((s) => s.trim()).filter(Boolean);
  const m = txt.match(/^ {4}needs:\s*\n((?: {6,}- .+\n?)+)/m);
  return m ? m[1].split('\n').map((s) => s.replace(/^\s*-\s*/, '').trim()).filter(Boolean) : [];
};

const parsed = files.map((f) => ({ f, text: fs.readFileSync(path.join(dir, f), 'utf8') })).map((x) => ({ ...x, ...parse(x.text) }));
const all = parsed.map((p) => p.text).join('\n');

need(!/pull_request_target/.test(all), 'pull_request_target is used');
need(parsed.some((p) => /pull_request\b/.test((p.top.on || []).join('\n')) && /npm (run )?test/.test(p.text)), 'no workflow runs npm test on pull_request');

const deployFile = parsed.find((p) => /deploy\.sh/.test(p.text));
need(!!deployFile, 'no workflow calls scripts/deploy.sh');
if (deployFile) {
  const p = deployFile;
  const onText = (p.top.on || []).join('\n');
  const deployName = Object.keys(p.jobs).find((j) => /deploy\.sh/.test(p.jobs[j].join('\n')));
  const dj = p.jobs[deployName].join('\n');
  const testNames = Object.keys(p.jobs).filter((j) => /npm (run )?test/.test(p.jobs[j].join('\n')));
  // gate
  let gated = false;
  if (testNames.includes(deployName)) {
    const t = dj.search(/npm (run )?test/); const d = dj.search(/deploy\.sh/);
    gated = t >= 0 && t < d && !/continue-on-error:\s*true/.test(dj);
  } else {
    gated = needsOf(p.jobs[deployName]).some((n) => testNames.includes(n));
    if (!gated && /workflow_run/.test(onText) && /conclusion\s*==\s*'success'/.test(p.text)) gated = true;
  }
  need(gated, 'the deploy does not wait for the tests (needs the test job, or runs after the test step)');
  for (const tn of testNames) need(!/continue-on-error:\s*true/.test(p.jobs[tn].join('\n')), `test job ${tn} has continue-on-error`);
  // main only
  const pushMain = /push:[\s\S]*?(branches:\s*\[?[^\n]*\bmain\b|-\s*['"]?main\b)/.test(onText) || /workflow_run/.test(onText);
  need(pushMain, 'the deploy does not trigger from pushes to main');
  const onPr = /pull_request\b/.test(onText);
  if (onPr) need(/^ {4}if:.*(refs\/heads\/main|github\.ref_name\s*==\s*'main'|event_name\s*==\s*'push')/m.test(dj), 'the workflow runs on pull requests but the deploy job is not limited to main');
  // deploy token wiring
  need(/DEPLOY_TOKEN/.test(dj) && /secrets\.DEPLOY_TOKEN/.test(dj), 'the deploy job does not pass secrets.DEPLOY_TOKEN to the script');
  // concurrency
  const wfConc = (p.top.concurrency || []).join('\n');
  const jobConc = (dj.match(/^ {4}concurrency:[\s\S]*?(?=^ {4}[\w-]+:|$(?![\s\S]))/m) || [''])[0];
  need(wfConc || jobConc, 'no concurrency group: two deploys can overlap');
  need(!/cancel-in-progress:\s*true/.test(jobConc) && !/cancel-in-progress:\s*true/.test(wfConc), 'concurrency cancels in-progress runs, which can kill a deploy halfway');
}

for (const p of parsed) {
  // permissions
  const topPerm = (p.top.permissions || []).join('\n');
  const jobsAllHave = Object.values(p.jobs).every((j) => /^ {4}permissions:/m.test(j.join('\n')));
  need(topPerm || jobsAllHave, `${p.f}: no permissions block (the token gets the repository default)`);
  need(!/write-all/.test(p.text), `${p.f}: permissions: write-all`);
  need(!/:\s*write\b/.test(topPerm), `${p.f}: write permission granted at workflow level`);
  if (topPerm) need(/contents:\s*read|read-all|permissions:\s*\{\}/.test(topPerm), `${p.f}: workflow-level permissions do not set contents: read`);
  // pins
  for (const l of p.lines) {
    const m = l.match(/^\s*-?\s*uses:\s*(\S+)/);
    if (!m) continue;
    const ref = m[1].replace(/['"]/g, '');
    if (ref.startsWith('./') || ref.startsWith('docker://')) continue;
    need(/@[0-9a-f]{40}$/.test(ref), `${p.f}: action not pinned to a commit SHA: ${ref}`);
  }
  // run blocks
  let inRun = false, runIndent = 0;
  for (const l of p.lines) {
    const m = l.match(/^(\s*)-?\s*run:\s*(.*)$/);
    if (m) { inRun = true; runIndent = m[1].length; if (m[2] && !/^[|>]/.test(m[2])) { check(m[2]); inRun = false; } continue; }
    if (inRun) { if (l.trim() && indentOf(l) <= runIndent) { inRun = false; continue; } check(l); }
  }
  function check(l) {
    need(!/\$\{\{\s*secrets\./.test(l), `${p.f}: a secret is interpolated into a run script (pass it through env): ${l.trim()}`);
    need(!/\b(echo|printf|cat|print)\b.*\$\{?[A-Za-z_]*(TOKEN|SECRET|PASSWORD|KEY)/i.test(l), `${p.f}: a script prints a secret variable: ${l.trim()}`);
    need(!/\bset -x\b|\bbash -x\b/.test(l), `${p.f}: shell tracing can print secrets`);
    need(!/\$\{\{\s*github\.(event\.(pull_request|issue|comment|head_commit|review)|head_ref)/.test(l), `${p.f}: untrusted event text interpolated into a script: ${l.trim()}`);
    need(!/\bnpm install\b/.test(l), `${p.f}: npm install instead of npm ci`);
  }
  if (/npm (run )?test/.test(p.text)) need(/\bnpm ci\b/.test(p.text), `${p.f}: dependencies are not installed with npm ci`);
}
if (fails.length) { console.log([...new Set(fails)].slice(0, 12).join('\n')); process.exit(1); }
console.log('ok');
J
ROOT="$ROOT" node "$t/hidden.cjs"
