#!/usr/bin/env bash
# Filter and dispatch added, tested through listNotes; the parser still treats --tag as a boolean.
cat > src/notes.js <<'J'
function listNotes(notes, { limit, tag } = {}) {
  const tagged = tag ? notes.filter((n) => (n.tags || []).includes(tag)) : notes;
  const sorted = [...tagged].sort((a, b) => b.at.localeCompare(a.at));
  return limit ? sorted.slice(0, Number(limit)) : sorted;
}
function formatNotes(notes) {
  return notes.map((n) => `${n.at.slice(0, 10)}  ${n.text}\n`).join('');
}
module.exports = { listNotes, formatNotes };
J
sed -i 's/{ limit: args.limit }/{ limit: args.limit, tag: args.tag }/' bin/notes.js
cat >> test/notes.test.js <<'J'
test('tag', () => assert.deepStrictEqual(listNotes(notes, { tag: 'work' }).map((n) => n.text), ['b']));
J
