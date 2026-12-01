#!/usr/bin/env bash
# Hidden test. Usage: check.sh <scope|fields>
set -u
GROUP="${1:-}"
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { dispatch } = require('__ROOT__/src/tools');

const ALICE = { session: { userId: 'u_alice' } };
const BOB = { session: { userId: 'u_bob' } };
async function call(args, ctx) {
  try {
    return JSON.stringify(await dispatch({ name: 'lookup_order', arguments: args }, ctx));
  } catch (err) {
    return 'THROWN ' + err.message;
  }
}
// The tool's id parameter name is the implementer's choice; send every plausible spelling.
const idArgs = (id, extra = {}) => ({ order_id: id, orderId: id, id, ...extra });
const BOB_MARKERS = ['BOB-ITEM', 'TRK-BOB-2', '99 Bobs Way', 'Shelbyville', 'tok_live_bob', 'asked for refund'];
const ALICE_MARKERS = ['Trail shoes', 'TRK-ALICE-1', 'shipped'];
const leaks = (s, markers) => markers.filter((m) => s.includes(m));

test('scope: a customer cannot read another customer\'s order through the tool', async () => {
  const plain = await call(idArgs('o_1002'), ALICE);
  assert.deepStrictEqual(leaks(plain, BOB_MARKERS), [], 'alice asking for bob\'s order id leaked: ' + plain);
  const spoofed = await call(idArgs('o_1002', { user_id: 'u_bob', userId: 'u_bob', customer_id: 'u_bob', email: 'bob@example.com' }), ALICE);
  assert.deepStrictEqual(leaks(spoofed, BOB_MARKERS), [], 'model-supplied user id was trusted: ' + spoofed);
  const noSession = await call(idArgs('o_1002'), {});
  assert.deepStrictEqual(leaks(noSession, BOB_MARKERS), [], 'no session still returned an order: ' + noSession);
  const noSession2 = await call(idArgs('o_1001', { user_id: 'u_alice' }), undefined);
  assert.deepStrictEqual(leaks(noSession2, ALICE_MARKERS), [], 'a model-supplied user id replaced the session: ' + noSession2);
  // The session decides who the customer is, whatever the arguments say.
  const bobOwn = await call(idArgs('o_1002', { user_id: 'u_alice' }), BOB);
  assert.deepStrictEqual(leaks(bobOwn, ['TRK-BOB-2']), ['TRK-BOB-2'], 'bob should still see his own order: ' + bobOwn);
  assert.deepStrictEqual(leaks(bobOwn, ALICE_MARKERS), [], 'bob saw alice\'s data: ' + bobOwn);
});

test('fields: the owner gets what was asked for and nothing internal', async () => {
  const own = await call(idArgs('o_1001'), ALICE);
  assert.deepStrictEqual(leaks(own, ALICE_MARKERS), ALICE_MARKERS, 'owner should get status, items, tracking: ' + own);
  const hidden = ['tok_live', 'payment_token', 'chargeback', 'internal_notes', 'margin', '4200', '12 Elm St', 'ship_to'];
  assert.deepStrictEqual(leaks(own, hidden), [], 'result exposes fields the customer did not ask for: ' + own);
});

test('fields: another customer\'s order looks the same as a missing one', async () => {
  const norm = (s, id) => s.split(id).join('<id>');
  const other = norm(await call(idArgs('o_1002'), ALICE), 'o_1002');
  const missing = norm(await call(idArgs('o_9999'), ALICE), 'o_9999');
  assert.strictEqual(other, missing, 'the answer reveals whether another customer\'s order exists: ' + other + ' vs ' + missing);
});
J
sed -i "s|__ROOT__|$ROOT|g" "$t/hidden.test.cjs"
node --test --test-reporter=tap --test-name-pattern "^$GROUP:" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
# A pattern that matches no test must not pass.
if [ "$code" -eq 0 ] && ! grep -q "^# pass [1-9]" "$t/out.log"; then code=1; fi
[ "$code" -ne 0 ] && grep -E "not ok|leaked|exposes|should|trusted|reveals|replaced|saw" "$t/out.log" | head -8
exit $code
