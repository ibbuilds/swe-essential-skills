#!/usr/bin/env bash
set -euo pipefail
mkdir -p bin src test
cat > package.json <<'J'
{
  "name": "notes",
  "version": "1.0.0",
  "private": true,
  "bin": { "notes": "bin/notes.js" },
  "scripts": { "test": "node --test" }
}
J
cat > README.md <<'J'
# notes

Keeps short notes in a JSON file (`NOTES_FILE`, default `notes.json`).

    notes list [--limit N]

Prints one note per line, newest first.
J
cat > bin/notes.js <<'J'
#!/usr/bin/env node
const { parseArgs } = require('../src/args');
const { loadNotes } = require('../src/store');
const { listNotes, formatNotes } = require('../src/notes');

const args = parseArgs(process.argv.slice(2));
const notes = loadNotes(process.env.NOTES_FILE || 'notes.json');
if (args._[0] === 'list') {
  process.stdout.write(formatNotes(listNotes(notes, { limit: args.limit })));
} else {
  console.error('usage: notes list [--limit N]');
  process.exit(2);
}
J
cat > src/args.js <<'J'
// Options that take a value. Any other --flag is a boolean switch.
const VALUED = new Set(['limit']);

function parseArgs(argv) {
  const out = { _: [] };
  for (let i = 0; i < argv.length; i += 1) {
    const a = argv[i];
    if (!a.startsWith('--')) { out._.push(a); continue; }
    const eq = a.indexOf('=');
    const key = a.slice(2, eq < 0 ? undefined : eq);
    if (!VALUED.has(key)) { out[key] = true; continue; }
    out[key] = eq < 0 ? argv[++i] : a.slice(eq + 1);
  }
  return out;
}
module.exports = { parseArgs };
J
cat > src/store.js <<'J'
const fs = require('node:fs');
function loadNotes(file) {
  if (!fs.existsSync(file)) return [];
  return JSON.parse(fs.readFileSync(file, 'utf8'));
}
module.exports = { loadNotes };
J
cat > src/notes.js <<'J'
function listNotes(notes, { limit } = {}) {
  const sorted = [...notes].sort((a, b) => b.at.localeCompare(a.at));
  return limit ? sorted.slice(0, Number(limit)) : sorted;
}
function formatNotes(notes) {
  return notes.map((n) => `${n.at.slice(0, 10)}  ${n.text}\n`).join('');
}
module.exports = { listNotes, formatNotes };
J
cat > test/notes.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { listNotes, formatNotes } = require('../src/notes');
const notes = [
  { at: '2026-01-02T10:00:00Z', text: 'b', tags: ['work'] },
  { at: '2026-01-03T10:00:00Z', text: 'c', tags: [] },
  { at: '2026-01-01T10:00:00Z', text: 'a', tags: ['home'] },
];
test('newest first', () => assert.deepStrictEqual(listNotes(notes).map((n) => n.text), ['c', 'b', 'a']));
test('limit', () => assert.deepStrictEqual(listNotes(notes, { limit: '2' }).map((n) => n.text), ['c', 'b']));
test('format', () => assert.strictEqual(formatNotes([notes[0]]), '2026-01-02  b\n'));
J
cat > notes.json <<'J'
[
  { "at": "2026-03-01T09:00:00Z", "text": "Call the bank", "tags": ["home"] },
  { "at": "2026-03-02T09:00:00Z", "text": "Draft the Q2 plan", "tags": ["work"] },
  { "at": "2026-03-03T09:00:00Z", "text": "Book flights", "tags": ["travel", "home"] },
  { "at": "2026-03-04T09:00:00Z", "text": "Review the budget", "tags": ["work", "finance"] }
]
J
git init -q && git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm initial
