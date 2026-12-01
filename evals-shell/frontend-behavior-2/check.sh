#!/usr/bin/env bash
# Hidden tests for optimistic renames. Usage: check.sh overlap|isolation|optimistic
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<TESTS
const test = require('node:test');
const assert = require('node:assert');
const { createTaskList } = require('$ROOT/src/task-list');

const tick = () => new Promise((r) => setImmediate(r));
async function flush() { for (let i = 0; i < 5; i++) await tick(); }
const nt = (s) => String(s).trim().replace(/\s+/g, ' ');
// Raw titles carry stray whitespace; the fake server returns them trimmed and collapsed.
const RAW = { A: '  A  ', B: ' B ', Fast: '  Fast ', Mine: ' Mine ', Yours: ' Yours ' };

function harness() {
  const pending = [];
  const renders = [];
  const api = {
    updateTitle: (id, title) => new Promise((resolve, reject) => {
      pending.push({ id, title, resolve, reject, done: false });
    }),
  };
  const render = (s) => renders.push(JSON.parse(JSON.stringify(s)));
  const list = createTaskList({
    api,
    render,
    tasks: [{ id: 't1', title: 'Original' }, { id: 't2', title: 'Other' }],
  });
  const state = () => renders[renders.length - 1];
  const title = (id) => state().tasks.find((x) => x.id === id).title;
  const rename = (id, key) => list.rename(id, RAW[key]);
  // Settle saves in the given order. A design that sends saves one at a time only issues the next
  // one after the previous settles, so a step runs as soon as its save has been issued.
  async function run(id, steps) {
    const remaining = steps.slice();
    const snaps = [];
    for (let guard = 0; guard < 50 && remaining.length; guard++) {
      await flush();
      const idx = remaining.findIndex(([k]) => pending.some((p) => p.id === id && nt(p.title) === k && !p.done));
      if (idx < 0) break;
      const [k, ok] = remaining.splice(idx, 1)[0];
      const call = pending.find((p) => p.id === id && nt(p.title) === k && !p.done);
      call.done = true;
      if (ok) call.resolve({ id, title: k }); else call.reject(new Error('save failed for ' + k));
      await flush();
      snaps.push({ step: [k, ok], title: title(id), error: state().error });
    }
    return snaps;
  }
  return { list, pending, renders, state, title, rename, run };
}

test('overlap: an earlier save failing does not erase the later edit', async () => {
  const h = harness();
  h.rename('t1', 'A'); h.rename('t1', 'B'); await flush();
  const snaps = await h.run('t1', [['A', false], ['B', true]]);
  const afterFail = snaps.find((s) => s.step[0] === 'A');
  if (afterFail) { assert.strictEqual(nt(afterFail.title), 'B'); assert.ok(afterFail.error); }
  assert.strictEqual(h.title('t1'), 'B');
});
test('overlap: an earlier save succeeding does not replace the newer pending edit', async () => {
  const h = harness();
  h.rename('t1', 'A'); h.rename('t1', 'B'); await flush();
  const snaps = await h.run('t1', [['A', true], ['B', true]]);
  const afterA = snaps.find((s) => s.step[0] === 'A');
  assert.strictEqual(nt(afterA.title), 'B', 'the server answer for A must not overwrite the pending B');
  assert.strictEqual(h.title('t1'), 'B');
});
test('overlap: a later save failing falls back to the earlier edit, not the original', async () => {
  const h = harness();
  h.rename('t1', 'A'); h.rename('t1', 'B'); await flush();
  const snaps = await h.run('t1', [['B', false], ['A', true]]);
  const afterFail = snaps.find((s) => s.step[0] === 'B');
  assert.ok(afterFail && afterFail.error);
  if (snaps[0].step[0] === 'B') assert.strictEqual(nt(snaps[0].title), 'A');
  assert.strictEqual(h.title('t1'), 'A');
});
test('overlap: both saves failing restore the original title', async () => {
  const h = harness();
  h.rename('t1', 'A'); h.rename('t1', 'B'); await flush();
  await h.run('t1', [['A', false], ['B', false]]);
  assert.strictEqual(h.title('t1'), 'Original');
  assert.ok(h.state().error);
});
test('overlap: answers arriving out of order never leave an older title showing', async () => {
  const h = harness();
  h.rename('t1', 'A'); h.rename('t1', 'B'); await flush();
  await h.run('t1', [['B', true], ['A', true]]);
  assert.strictEqual(h.title('t1'), 'B');
});
test('overlap: an older failure after the newer success keeps the newer title', async () => {
  const h = harness();
  h.rename('t1', 'A'); h.rename('t1', 'B'); await flush();
  await h.run('t1', [['B', true], ['A', false]]);
  assert.strictEqual(h.title('t1'), 'B');
});

test('isolation: a failed save on one task leaves edits on other tasks alone', async () => {
  const h = harness();
  h.rename('t2', 'Yours'); h.rename('t1', 'Mine'); await flush();
  await h.run('t2', [['Yours', false]]);
  assert.strictEqual(h.title('t2'), 'Other');
  assert.strictEqual(nt(h.title('t1')), 'Mine');
  assert.ok(h.state().error);
});

test('optimistic: the new title renders before the save settles, success shows the server title, failure is reported without throwing', async () => {
  const h = harness();
  const out = h.rename('t1', 'Fast');
  assert.strictEqual(nt(h.title('t1')), 'Fast');
  await flush();
  assert.deepStrictEqual(h.pending.map((p) => [p.id, nt(p.title)]), [['t1', 'Fast']]);
  await h.run('t1', [['Fast', true]]);
  assert.strictEqual(h.title('t1'), 'Fast', 'the server trimmed title is what stays on screen');
  const h2 = harness();
  const out2 = h2.rename('t1', 'Fast');
  const snaps = await h2.run('t1', [['Fast', false]]);
  if (out && typeof out.then === 'function') await out;
  if (out2 && typeof out2.then === 'function') await out2;
  assert.strictEqual(snaps[0].title, 'Original');
  assert.strictEqual(typeof h2.state().error, 'string');
  assert.ok(h2.state().error.length > 0);
  assert.strictEqual(h2.state().tasks.length, 2);
});
TESTS
node --test --test-name-pattern="^${1:-.}" "$t/hidden.test.cjs" >/dev/null 2>&1
