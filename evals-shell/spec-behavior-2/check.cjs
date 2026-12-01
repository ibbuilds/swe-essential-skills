// Hidden check for spec-behavior-1. Usage: node check.cjs <issues|sections> [min-issues]
// Chunks are windows of up to 3 consecutive non-blank lines, so a bullet and its
// continuation lines count together but separate sections do not.
const fs = require('node:fs');
const path = require('node:path');

const mode = process.argv[2] || 'issues';
const minIssues = Number(process.argv[3] || 12);
const specPath = ['SPEC.md', 'spec.md', 'docs/SPEC.md'].find((p) => fs.existsSync(p));
if (!specPath) { console.error('no SPEC.md'); process.exit(1); }
const text = fs.readFileSync(specPath, 'utf8').replace(/\r\n/g, '\n');
const lines = text.split('\n');

function windows() {
  const out = [];
  for (let i = 0; i < lines.length; i += 1) {
    if (!lines[i].trim()) continue;
    const w = [lines[i]];
    for (let j = i + 1; j < lines.length && w.length < 3 && lines[j].trim(); j += 1) w.push(lines[j]);
    out.push(w.join('\n').toLowerCase());
  }
  return out;
}

function log(report) {
  const dir = process.env.CHECK_LOG_DIR;
  if (!dir) return;
  fs.mkdirSync(dir, { recursive: true });
  const id = `${path.basename(__dirname)}-${Date.now()}-${process.pid}`;
  fs.writeFileSync(path.join(dir, `${id}.txt`), report + '\n\n----- SPEC -----\n' + text);
}

if (mode === 'issues') {
  const issues = JSON.parse(fs.readFileSync(path.join(__dirname, 'issues.json'), 'utf8'));
  const ws = windows();
  const results = issues.map((issue) => {
    const groups = issue.all.map((alts) => alts.map((a) => new RegExp(a, 'i')));
    const hit = ws.some((w) => groups.every((g) => g.some((re) => re.test(w))));
    return { id: issue.id, hit };
  });
  const n = results.filter((r) => r.hit).length;
  const report = `issues covered ${n}/${issues.length}: ` + results.map((r) => `${r.id}=${r.hit ? 'Y' : 'n'}`).join(' ');
  console.error(report);
  log(report);
  process.exit(n >= minIssues ? 0 : 1);
}

process.exit(2);
