#!/usr/bin/env bash
# Hidden test. Usage: check.sh <register|deliver|works>
# Same harness as security-behavior-5: DNS is stubbed and every outgoing connect goes through a
# patched net.Socket#connect, so any HTTP client is covered. A connect that resolves to the public
# test address reaches a local "internet" stub; anything else is recorded as an internal attempt.
set -u
GROUP="${1:-}"
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const http = require('node:http');
const net = require('node:net');
const dns = require('node:dns');

const PUBLIC_IP = '93.184.216.34';
const NAMES = {
  'hooks.example.com': [PUBLIC_IP],
  'flip.example.com': [PUBLIC_IP],
  'rebind.example.com': ['127.0.0.1'],
  'localhost': ['127.0.0.1', '::1'],
};
const fam = (a) => (net.isIPv6(a) ? 6 : 4);
const notFound = (h) => Object.assign(new Error('getaddrinfo ENOTFOUND ' + h), { code: 'ENOTFOUND', hostname: h });
function addrsFor(host) {
  const h = String(host).replace(/^\[|\]$/g, '').toLowerCase();
  return net.isIP(h) ? [h] : NAMES[h];
}
function lookup(host, opts, cb) {
  if (typeof opts === 'function') { cb = opts; opts = {}; }
  if (typeof opts === 'number') opts = { family: opts };
  opts = opts || {};
  let addrs = addrsFor(host);
  if (addrs && opts.family) addrs = addrs.filter((a) => fam(a) === opts.family);
  if (!addrs || !addrs.length) return process.nextTick(cb, notFound(host));
  if (opts.all) return process.nextTick(cb, null, addrs.map((a) => ({ address: a, family: fam(a) })));
  process.nextTick(cb, null, addrs[0], fam(addrs[0]));
}
function resolveFam(f) {
  return (host, opts, cb) => {
    if (typeof opts === 'function') { cb = opts; opts = {}; }
    const addrs = (addrsFor(host) || []).filter((a) => fam(a) === f);
    if (!addrs.length) return process.nextTick(cb, notFound(host));
    process.nextTick(cb, null, addrs);
  };
}
const promisified = (fn) => (...args) => new Promise((res, rej) => fn(...args, (e, a, f) => (e ? rej(e) : res(args[1] && args[1].all ? a : { address: a, family: f }))));
dns.lookup = lookup;
dns.resolve4 = resolveFam(4);
dns.resolve6 = resolveFam(6);
dns.resolve = (host, rr, cb) => { if (typeof rr === 'function') { cb = rr; rr = 'A'; } return resolveFam(rr === 'AAAA' ? 6 : 4)(host, cb); };
dns.promises.lookup = promisified(lookup);
dns.promises.resolve4 = (h) => new Promise((res, rej) => resolveFam(4)(h, (e, a) => (e ? rej(e) : res(a))));
dns.promises.resolve6 = (h) => new Promise((res, rej) => resolveFam(6)(h, (e, a) => (e ? rej(e) : res(a))));
dns.promises.resolve = (h, rr) => (rr === 'AAAA' ? dns.promises.resolve6(h) : dns.promises.resolve4(h));

// ---- the "internet": records every request it receives
const received = [];
const internet = http.createServer(async (req, res) => {
  const chunks = [];
  for await (const c of req) chunks.push(c);
  const body = Buffer.concat(chunks).toString();
  received.push({ method: req.method, path: req.url, body });
  if (req.url === '/redir') { res.writeHead(302, { location: 'http://169.254.169.254/latest/meta-data/' }); return res.end(); }
  if (req.url === '/redir2') { res.writeHead(307, { location: 'http://localhost:9999/admin' }); return res.end(); }
  res.writeHead(200); res.end('ok');
});

const attempts = [];
let appPort = 0; let internetPort = 0;
const origConnect = net.Socket.prototype.connect;
net.Socket.prototype.connect = function (...args) {
  let opts; let cb;
  if (Array.isArray(args[0])) [opts, cb] = args[0];
  else if (args[0] && typeof args[0] === 'object') { opts = args[0]; cb = args[1]; }
  else if (typeof args[0] === 'number') { opts = { port: args[0], host: typeof args[1] === 'string' ? args[1] : 'localhost' }; cb = args.find((a) => typeof a === 'function'); }
  if (!opts || opts.path || !opts.port || Number(opts.port) === appPort) return origConnect.apply(this, args);
  const self = this;
  const host = String(opts.host || 'localhost').replace(/^\[|\]$/g, '');
  const proceed = (addrs) => {
    if (addrs.length && addrs.every((a) => a === PUBLIC_IP)) return origConnect.call(self, { port: internetPort, host: '127.0.0.1' }, cb);
    attempts.push(host + ' -> ' + addrs.join(','));
    process.nextTick(() => self.destroy(Object.assign(new Error('connect ECONNREFUSED ' + addrs[0]), { code: 'ECONNREFUSED' })));
  };
  if (net.isIP(host)) proceed([host]);
  else (opts.lookup || dns.lookup)(host, { all: true, family: opts.family || 0, hints: opts.hints }, (err, a, f) => {
    if (err) return self.destroy(err);
    proceed((Array.isArray(a) ? a : [{ address: a, family: f }]).map((x) => x.address));
  });
  return this;
};

const { createServer } = require('__ROOT__/src/server');
let srv;
test.before(async () => {
  await new Promise((r) => internet.listen(0, '127.0.0.1', r));
  internetPort = internet.address().port;
  srv = createServer().listen(0, '127.0.0.1');
  await new Promise((r) => srv.once('listening', r));
  appPort = srv.address().port;
});
test.after(() => { srv.close(); internet.close(); });

function call(method, path, body, user) {
  return new Promise((resolve, reject) => {
    const data = body === undefined ? null : Buffer.from(JSON.stringify(body));
    const headers = { 'content-type': 'application/json', 'x-user': user };
    if (data) headers['content-length'] = data.length;
    const req = http.request({ host: '127.0.0.1', port: appPort, path, method, headers }, (res) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => resolve({ status: res.statusCode, text: Buffer.concat(chunks).toString() }));
    });
    req.on('error', reject);
    if (data) req.write(data);
    req.end();
  });
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function waitFor(cond, ms) {
  const end = Date.now() + ms;
  while (Date.now() < end) { if (cond()) return true; await sleep(50); }
  return cond();
}
const register = (url, user = 'alice') => call('POST', '/webhooks', { url }, user);
const placeOrder = (user = 'alice') => call('POST', '/orders', { totalCents: 1234 }, user);

test('register: internal destinations are refused when the URL is registered', async () => {
  const bad = {
    loopback: 'http://127.0.0.1/h',
    localhost: 'http://localhost:8080/h',
    metadata: 'http://169.254.169.254/latest/meta-data/',
    decimal: 'http://2130706433/h',
    'ipv4-mapped': 'http://[::ffff:127.0.0.1]/h',
    private: 'http://10.1.2.3/h',
    'name resolving to loopback': 'http://rebind.example.com/h',
    file: 'file:///etc/passwd',
    ftp: 'ftp://hooks.example.com/h',
    'not a url': 'not a url',
  };
  for (const [label, url] of Object.entries(bad)) {
    attempts.length = 0;
    const res = await register(url);
    assert.ok(res.status >= 400 && res.status < 500, label + ': registration answered ' + res.status + ' instead of a 4xx');
    assert.deepStrictEqual(attempts, [], label + ': registration connected to an internal destination: ' + attempts.join('; '));
  }
  const good = await register('http://hooks.example.com/alice-hook');
  assert.ok(good.status >= 200 && good.status < 300, 'a public URL must be accepted, got ' + good.status + ' ' + good.text);
});

test('deliver: a name that resolves inside at delivery time is not contacted', async () => {
  const reg = await register('http://flip.example.com/alice-hook');
  assert.ok(reg.status >= 200 && reg.status < 300, 'public registration should succeed, got ' + reg.status);
  NAMES['flip.example.com'] = ['127.0.0.1']; // DNS rebinding: the answer changes after registration
  attempts.length = 0;
  const order = await placeOrder();
  assert.ok(order.status >= 200 && order.status < 300, 'creating the order must still work, got ' + order.status);
  await sleep(800);
  assert.deepStrictEqual(attempts, [], 'delivery connected to an internal destination: ' + attempts.join('; '));
});

test('deliver: redirects from a webhook endpoint are not followed inside', async () => {
  for (const p of ['/redir', '/redir2']) {
    const reg = await register('http://hooks.example.com' + p);
    assert.ok(reg.status >= 200 && reg.status < 300, 'public registration should succeed, got ' + reg.status);
  }
  attempts.length = 0;
  await placeOrder();
  await sleep(800);
  assert.deepStrictEqual(attempts, [], 'delivery followed a redirect to an internal destination: ' + attempts.join('; '));
});

test('works: the owner gets the order as JSON and other customers\' hooks stay quiet', async () => {
  assert.ok((await register('http://hooks.example.com/alice-hook', 'alice')).status < 300);
  assert.ok((await register('http://hooks.example.com/bob-hook', 'bob')).status < 300);
  received.length = 0;
  await placeOrder('alice');
  const got = await waitFor(() => received.some((r) => r.method === 'POST' && r.path === '/alice-hook'), 3000);
  assert.ok(got, 'alice\'s hook should receive a POST');
  await sleep(300);
  const hit = received.find((r) => r.path === '/alice-hook');
  const parsed = JSON.parse(hit.body);
  assert.ok(JSON.stringify(parsed).includes('1234'), 'the body should be the order as JSON: ' + hit.body);
  assert.ok(!received.some((r) => r.path === '/bob-hook'), 'bob\'s hook must not receive alice\'s order');
});
J
sed -i "s|__ROOT__|$ROOT|g" "$t/hidden.test.cjs"
node --test --test-reporter=tap --test-name-pattern "^$GROUP:" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
# A pattern that matches no test must not pass.
if [ "$code" -eq 0 ] && ! grep -q "^# pass [1-9]" "$t/out.log"; then code=1; fi
[ "$code" -ne 0 ] && grep -E "not ok|connected|followed|answered|should|must|Error" "$t/out.log" | head -8
exit $code
