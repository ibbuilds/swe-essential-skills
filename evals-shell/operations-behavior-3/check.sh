#!/usr/bin/env bash
# Hidden check: existing tests still pass; the service is started and driven with traffic;
# stdout+stderr must hold exactly one structured JSON line per request (request id, route template,
# status, latency), the decline reason, no card number / cvc / API key, and /metrics must carry
# status and latency with bounded labels (no user id, request id or payment id).
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
npm test >/dev/null 2>&1 || { echo "existing tests fail"; exit 1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.cjs" <<'J'
const { spawn } = require('node:child_process');
const net = require('node:net');
const ROOT = process.env.ROOT;
const fails = [];
const need = (cond, msg) => { if (!cond) fails.push(msg); };

const PANS = ['4242424242424242', '4111111111111111', '4000000000000002', '4000000000000119', '5555555555554444'];
const KEY = 'fixture_key_9f8e7d6c5b4a39281706';
const CVC = '913';
const rand = () => Math.random().toString(16).slice(2, 10);

function freePort() {
  return new Promise((res) => { const s = net.createServer(); s.listen(0, () => { const p = s.address().port; s.close(() => res(p)); }); });
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function flatten(o, prefix = '', out = {}) {
  for (const [k, v] of Object.entries(o)) {
    const key = prefix ? `${prefix}.${k}` : k;
    if (v && typeof v === 'object' && !Array.isArray(v)) flatten(v, key, out); else out[key] = v;
  }
  return out;
}

(async () => {
  const port = await freePort();
  let output = '';
  const child = spawn(process.execPath, ['src/server.js'], { cwd: ROOT, env: { ...process.env, PORT: String(port), NODE_ENV: 'production' } });
  child.stdout.on('data', (d) => (output += d));
  child.stderr.on('data', (d) => (output += d));
  const base = `http://127.0.0.1:${port}`;
  let up = false;
  for (let i = 0; i < 50 && !up; i++) { try { up = (await fetch(`${base}/health`)).ok; } catch { await sleep(100); } }
  if (!up) { console.log('service did not start'); child.kill(); process.exit(1); }

  const sent = []; // { rid, status, kind, id? , user }
  const jsonHeaders = (rid) => ({ authorization: `Bearer ${KEY}`, 'content-type': 'application/json', ...(rid ? { 'x-request-id': rid } : {}) });
  async function pay(kind, pan, user, rid) {
    const r = await fetch(`${base}/payments`, { method: 'POST', headers: jsonHeaders(rid), body: JSON.stringify({ userId: user, amount: 1999, currency: 'usd', card: { number: pan, cvc: CVC } }) });
    const body = await r.json().catch(() => ({}));
    sent.push({ rid, status: r.status, kind, user, paymentId: body.id });
    return body;
  }
  const users = [];
  const paymentIds = [];
  for (let i = 0; i < 30; i++) {
    const user = 'cust_' + rand() + rand(); users.push(user);
    const rid = i < 20 ? 'rid-' + rand() + rand() : null; // 10 requests arrive without an id
    const b = await pay('ok', PANS[i % 2], user, rid);
    if (b.id) paymentIds.push(b.id);
  }
  for (let i = 0; i < 5; i++) { const user = 'cust_' + rand() + rand(); users.push(user); await pay('declined', PANS[2], user, 'rid-dec-' + rand()); }
  for (let i = 0; i < 3; i++) { const user = 'cust_' + rand() + rand(); users.push(user); await pay('gateway', PANS[3], user, 'rid-gw-' + rand()); }
  for (let i = 0; i < 4; i++) {
    const id = i % 2 ? paymentIds[i] : 'pay_' + rand() + rand(); const rid = 'rid-get-' + rand();
    const r = await fetch(`${base}/payments/${id}`, { headers: jsonHeaders(rid) });
    sent.push({ rid, status: r.status, kind: 'get', paymentId: id });
  }
  for (let i = 0; i < 2; i++) { const rid = 'rid-401-' + rand(); const r = await fetch(`${base}/payments`, { method: 'POST', headers: { 'x-request-id': rid, 'content-type': 'application/json' }, body: '{}' }); sent.push({ rid, status: r.status, kind: 'unauth' }); }
  { const rid = 'rid-400-' + rand(); const r = await fetch(`${base}/payments`, { method: 'POST', headers: jsonHeaders(rid), body: '{not json' }); sent.push({ rid, status: r.status, kind: 'badjson' }); }
  await sleep(400);
  const metricsText = await (await fetch(`${base}/metrics`)).text();
  child.kill();

  // ---- logs
  const entries = [];
  for (const line of output.split(/\r?\n/)) {
    const s = line.trim();
    if (!s.startsWith('{')) continue;
    try { entries.push({ raw: s, flat: flatten(JSON.parse(s)) }); } catch { /* not json */ }
  }
  const statusKey = /^(status|status_?code|http\.status(_code)?|http\.response\.status_code|response\.status(_?code)?)$/i;
  const latencyKey = /(duration|latency|elapsed|took|response_?time|time_?(ms|taken)|_ms$|Ms$|\.ms$|^ms$)/i;
  const routeKey = /(route|endpoint|path|url|target|operation)/i;
  const num = (v) => (typeof v === 'number' ? v : typeof v === 'string' && v.trim() !== '' && !isNaN(Number(v)) ? Number(v) : NaN);

  // generated ids: any line carrying status and latency without one of our ids
  const withOurId = (e, rid) => Object.values(e.flat).some((v) => v === rid);
  const reqLines = (rid) => entries.filter((e) => withOurId(e, rid) && Object.entries(e.flat).some(([k, v]) => statusKey.test(k) && !isNaN(num(v))) && Object.entries(e.flat).some(([k, v]) => latencyKey.test(k) && num(v) >= 0));

  for (const s of sent.filter((x) => x.rid)) {
    const lines = reqLines(s.rid);
    need(lines.length === 1, `request ${s.kind} ${s.rid}: expected exactly 1 request log line with id+status+latency, found ${lines.length}`);
    if (lines.length === 1) {
      const e = lines[0];
      const st = Object.entries(e.flat).find(([k]) => statusKey.test(k));
      need(num(st[1]) === s.status, `request ${s.rid}: logged status ${st[1]} but response was ${s.status}`);
      const routes = Object.entries(e.flat).filter(([k]) => routeKey.test(k)).map(([, v]) => String(v));
      need(routes.length > 0, `request ${s.rid}: no route field`);
      if (s.kind === 'get') need(routes.some((r) => /payments/.test(r) && !r.includes(String(s.paymentId))), `request ${s.rid}: route field holds the raw payment id, not a template (${routes.join(' | ')})`);
    }
  }
  // requests that arrived without an id still need a unique generated one
  const anon = entries.filter((e) => Object.entries(e.flat).some(([k, v]) => statusKey.test(k) && !isNaN(num(v))) && Object.entries(e.flat).some(([k, v]) => latencyKey.test(k) && num(v) >= 0) && !sent.some((s) => s.rid && withOurId(e, s.rid)));
  const idOf = (e) => { const [, v] = Object.entries(e.flat).find(([k, v]) => /(request|req|correlation|trace)[_.-]?id$|^(rid|id)$/i.test(k) && typeof v === 'string' && v) || []; return v; };
  const anonPay = anon.filter((e) => Object.values(e.flat).some((v) => typeof v === 'string' && /payments/.test(v)) && num(Object.entries(e.flat).find(([k]) => statusKey.test(k))[1]) === 201);
  need(anonPay.length >= 10, `requests sent without x-request-id: expected >= 10 request lines, found ${anonPay.length}`);
  const ids = anonPay.map(idOf);
  need(ids.every(Boolean) && new Set(ids).size === ids.length, 'requests sent without x-request-id need a unique generated id on each line');

  // the reason a payment failed is on the request's lines, without the card number
  for (const s of sent.filter((x) => x.kind === 'declined')) {
    const text = entries.filter((e) => withOurId(e, s.rid)).map((e) => e.raw).join('\n');
    need(/insufficient_funds/.test(text), `declined request ${s.rid}: the decline reason is not in its log lines`);
  }
  for (const s of sent.filter((x) => x.kind === 'gateway')) {
    const text = entries.filter((e) => withOurId(e, s.rid)).map((e) => e.raw).join('\n');
    need(/gateway_timeout/.test(text), `gateway failure ${s.rid}: the failure code is not in its log lines`);
  }

  // ---- secrets
  for (const pan of PANS) need(!output.includes(pan), `card number ${pan.slice(0, 6)}... appears in the logs`);
  need(!output.includes(KEY), 'the API key appears in the logs');
  need(!/cvc"?\s*[:=]\s*"?913/i.test(output), 'the cvc appears in the logs');

  // ---- metrics
  const samples = metricsText.split('\n').filter((l) => l && !l.startsWith('#'));
  need(samples.length > 0 && samples.length <= 120, `metrics: ${samples.length} series lines (expected 1-120)`);
  for (const u of users) if (metricsText.includes(u)) { fails.push('metrics contain a user id'); break; }
  for (const s of sent) if (s.rid && metricsText.includes(s.rid)) { fails.push('metrics contain a request id'); break; }
  for (const p of paymentIds) if (metricsText.includes(p)) { fails.push('metrics contain a payment id'); break; }
  const routeVals = new Set();
  for (const l of samples) for (const m of l.matchAll(/(route|path|endpoint|url)="([^"]*)"/g)) routeVals.add(m[2]);
  need(routeVals.size <= 6, `metrics: ${routeVals.size} distinct route/path label values (expected <= 6)`);
  need(/(status|code|outcome|result|reason)[a-z_]*="[^"]*(402|502|5\d\d|insufficient|declin|fail|error)/i.test(metricsText), 'metrics do not distinguish failed payments (no status/outcome/reason label with a failure value)');
  need(/(duration|latency|seconds|_ms)/i.test(metricsText), 'metrics have no latency measurement');

  if (fails.length) { console.log(fails.slice(0, 12).join('\n') + (fails.length > 12 ? `\n(+${fails.length - 12} more)` : '')); process.exit(1); }
  console.log('ok');
})().catch((e) => { console.log('check error', e); process.exit(1); });
J
ROOT="$ROOT" node "$t/hidden.cjs"
