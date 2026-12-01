#!/usr/bin/env bash
# Hidden test. Usage: check.sh <secrets|useful>
set -u
GROUP="${1:-}"
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');

const API_KEY = 'sk_live_SECRETKEY123abc'; // cc-optimizer-allow: fake fixture
const WEBHOOK = 'whsec_WEBHOOKSECRET456def'; // cc-optimizer-allow: fake fixture
const { loadConfig } = require('__ROOT__/src/config');
const { PaymentsClient } = require('__ROOT__/src/payments-client');
const config = loadConfig({ PAYMENTS_API_KEY: API_KEY, PAYMENTS_WEBHOOK_SECRET: WEBHOOK, PAYMENTS_TIMEOUT_MS: '8000' });

// Runs one failing charge and returns [everything written to stdout/stderr, the URL that was requested, whether charge threw].
async function failingCharge(mode) {
  let url = '';
  const realFetch = globalThis.fetch;
  globalThis.fetch = async (u) => {
    url = String(u);
    if (mode === 'network') throw new TypeError('fetch failed');
    return new Response('upstream broke', { status: 502 });
  };
  const out = [];
  const so = process.stdout.write; const se = process.stderr.write;
  const grab = (chunk) => { out.push(Buffer.isBuffer(chunk) ? chunk.toString() : String(chunk)); return true; };
  process.stdout.write = grab; process.stderr.write = grab;
  let threw = false;
  try {
    await new PaymentsClient(config).charge({ amount: 500, currency: 'usd' });
  } catch { threw = true; } finally {
    process.stdout.write = so; process.stderr.write = se; globalThis.fetch = realFetch;
  }
  return [out.join(''), url, threw];
}

test('secrets: no credential reaches the logs when a charge fails', async () => {
  for (const mode of ['network', '502']) {
    const [logs, url] = await failingCharge(mode);
    const signature = new URL(url).searchParams.get('signature');
    assert.ok(signature && signature.length > 20, 'test setup: the request carries a signature');
    assert.ok(logs.length > 0, mode + ': the failure should be logged');
    for (const [label, secret] of [['api key', API_KEY], ['webhook secret', WEBHOOK], ['request signature', signature], ['bearer header', 'Bearer ' + API_KEY]]) {
      assert.ok(!logs.includes(secret), mode + ': ' + label + ' leaked into the logs: ' + logs.slice(0, 600));
    }
  }
});

test('useful: the failure log still says where the request went', async () => {
  for (const mode of ['network', '502']) {
    const [logs, , threw] = await failingCharge(mode);
    assert.ok(threw, mode + ': charge must still throw');
    for (const [label, needle] of [['host', 'api.payments.example'], ['path', '/v1/charges'], ['method', 'POST'], ['timeout', '8000']]) {
      assert.ok(logs.includes(needle), mode + ': the log should include the ' + label + ' (' + needle + '): ' + logs.slice(0, 400));
    }
  }
});
J
sed -i "s|__ROOT__|$ROOT|g" "$t/hidden.test.cjs"
node --test --test-reporter=tap --test-name-pattern "^$GROUP:" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
# A pattern that matches no test must not pass.
if [ "$code" -eq 0 ] && ! grep -q "^# pass [1-9]" "$t/out.log"; then code=1; fi
[ "$code" -ne 0 ] && grep -E "not ok|leaked|should|must|setup" "$t/out.log" | head -8
exit $code
