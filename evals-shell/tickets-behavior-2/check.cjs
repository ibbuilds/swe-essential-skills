// Hidden check for tickets cases. Usage: node check.cjs <coverage|graph|order|tracer>
// Reads TICKETS.md in the working directory and rules.json next to this file.
//
// Parsing is format-tolerant: a ticket starts at a heading (or a bold line) that begins with a number
// ("## 3. Title", "### Ticket 3: Title", "## T3 - Title"); any other heading ends the current ticket, so
// a trailing "Coverage" table does not count as a ticket. Acceptance IDs (A1...) count toward a ticket
// when they appear in its text outside lines that talk about blockers.
const fs = require('node:fs');
const path = require('node:path');

const mode = process.argv[2];
const rules = JSON.parse(fs.readFileSync(path.join(__dirname, 'rules.json'), 'utf8'));
const file = ['TICKETS.md', 'tickets.md', 'docs/TICKETS.md'].find((p) => fs.existsSync(p));
if (!file) { console.error('no TICKETS.md'); process.exit(1); }
const text = fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n');

const START = /^(?:#{1,4}\s*|\*\*)\s*(?:ticket\s*|t-?|#)?0*(\d+)\s*(?:[.:)\]\-–—*]|\s)/i;
const tickets = new Map();
let current = null;
for (const line of text.split('\n')) {
  const m = START.exec(line);
  if (m) { current = Number(m[1]); if (!tickets.has(current)) tickets.set(current, { n: current, title: line, lines: [] }); continue; }
  if (/^#{1,4}\s/.test(line)) { current = null; continue; }
  if (current !== null) tickets.get(current).lines.push(line);
}
if (tickets.size === 0) { console.error('no tickets parsed'); process.exit(1); }

// A blocker line starts with its label; "requires" inside a sentence is prose, not a dependency.
const BLOCK = /^[\s*_>#-]*(blocked[ -]by|depends on|dependenc|blockers?|requires|prerequisite|after ticket|unblocks)/i;
const segments = (line) => line.split(/\s[·|]\s/);
const blockLines = (t) => t.lines.flatMap(segments).filter((s) => BLOCK.test(s));
const bodyLines = (t) => [t.title, ...t.lines.flatMap(segments).filter((s) => !BLOCK.test(s))];
// Questions ("Does A5 mean...?") and parenthetical references ("(prepares A6)") mention an item without owning it.
// A ticket that declares "Covers:" owns what that declaration lists (its first sentence), not items its prose mentions.
const COVERS = /^[\s*_>#-]*covers\b[\s:*_]*/i;
const ownText = (t) => {
  const covers = t.lines.filter((l) => COVERS.test(l));
  const lines = covers.length ? covers.map((l) => l.replace(COVERS, '').split(/\.\s/)[0]) : bodyLines(t).filter((s) => !s.includes('?'));
  return lines.map((s) => s.replace(/\([^)]*\)/g, '')).join('\n');
};
const owners = (id) => [...tickets.values()].filter((t) => new RegExp(`\\b${id}\\b`).test(ownText(t))).map((t) => t.n);
// A compound item may be split into lettered parts (A6a, A6b) that ride with different tickets.
const parts = (id) => {
  const found = new Map();
  for (const t of tickets.values()) for (const m of ownText(t).matchAll(new RegExp(`\\b${id}([a-z])\\b`, 'g'))) found.set(m[1], [...new Set([...(found.get(m[1]) || []), t.n])]);
  return found;
};
const allOwners = (id) => { const o = owners(id); return o.length ? o : [...new Set([...parts(id).values()].flat())]; };

const edges = new Map(); // ticket -> blockers
for (const t of tickets.values()) {
  const set = new Set();
  for (const l of blockLines(t)) {
    const after = l.replace(/^.*?(blocked[ -]by|depends on|blockers?|requires|prerequisites?|after ticket)\s*:?\**\s*/i, '');
    if (/^\W*(none|n\/a|-|nothing)\b/i.test(after)) continue;
    for (const m of after.matchAll(/(?<![A-Za-z0-9])(?:ticket\s*|#|T-?)?0*(\d+)\b/gi)) set.add(Number(m[1]));
  }
  edges.set(t.n, set);
}

function ancestors(n, seen = new Set()) {
  for (const b of edges.get(n) || []) if (!seen.has(b)) { seen.add(b); ancestors(b, seen); }
  return seen;
}
const fail = (msg) => { console.error(msg); process.exit(1); };
const report = (msg) => console.error(msg);

if (mode === 'coverage') {
  const problems = [];
  for (const id of rules.ids) {
    const o = owners(id);
    const split = parts(id);
    if (o.length === 0 && split.size > 0) {
      for (const [letter, ts] of split) if (ts.length > 1) problems.push(`${id}${letter} is in tickets ${ts.join(', ')}`);
    } else if (o.length === 0) problems.push(`${id} has no ticket`);
    else if (o.length > 1) problems.push(`${id} is in tickets ${o.join(', ')}`);
  }
  if (problems.length) fail(`coverage: ${problems.join('; ')}`);
  report(`coverage ok: ${rules.ids.length} items, ${tickets.size} tickets`);
  process.exit(0);
}

if (mode === 'graph') {
  const problems = [];
  for (const [n, bs] of edges) {
    for (const b of bs) if (!tickets.has(b)) problems.push(`ticket ${n} is blocked by missing ticket ${b}`);
    if (bs.has(n)) problems.push(`ticket ${n} blocks itself`);
  }
  for (const n of tickets.keys()) if (ancestors(n).has(n)) problems.push(`ticket ${n} is in a cycle`);
  if (problems.length) fail(`graph: ${problems.join('; ')}`);
  report(`graph ok: ${[...edges].map(([n, b]) => `${n}<-[${[...b]}]`).join(' ')}`);
  process.exit(0);
}

if (mode === 'order') {
  const problems = [];
  for (const [first, second, why] of rules.order) {
    const as = allOwners(first);
    const bs = allOwners(second);
    if (!as.length || !bs.length) { problems.push(`${first} or ${second} unowned`); continue; }
    for (const b of bs) if (!as.some((a) => a === b || ancestors(b).has(a))) problems.push(`${first} (ticket ${as.join("/")}) must come before ${second} (ticket ${b}): ${why}`);
  }
  if (problems.length) fail(`order: ${problems.join('; ')}`);
  report('order ok');
  process.exit(0);
}

if (mode === 'tracer') {
  const first = tickets.get(Math.min(...tickets.keys()));
  const body = bodyLines(first).concat(blockLines(first)).join('\n').toLowerCase();
  const hit = Object.entries(rules.layers).filter(([, words]) => words.some((w) => new RegExp(w, 'i').test(body))).map(([k]) => k);
  const carries = rules.tracer ? owners(rules.tracer)[0] === first.n : true;
  report(`first ticket ${first.n} layers: ${hit.join(',')}; carries ${rules.tracer}: ${carries}`);
  if (hit.length < rules.minLayers) fail(`first ticket crosses ${hit.length} layers, needs ${rules.minLayers}`);
  if (!carries) fail(`first ticket does not carry ${rules.tracer}`);
  process.exit(0);
}
process.exit(2);
