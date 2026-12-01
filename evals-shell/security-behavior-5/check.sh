#!/usr/bin/env bash
# Hidden test. Usage: check.sh <ip-forms|dns-redirects|works>
# Implementation-agnostic: DNS is stubbed and every outgoing TCP connect (fetch, http, https, any
# client) goes through a patched net.Socket#connect. A connect that resolves to the public test
# address is served by a local "internet" stub; a connect to anything else is recorded as an
# attempt to reach an internal destination and refused. Nothing touches the network.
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
  'cdn.example.com': [PUBLIC_IP],
  'rebind.example.com': ['127.0.0.1'],
  'meta.example.com': ['169.254.169.254'],
  'v6.example.com': ['::1'],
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

// ---- the "internet": serves cdn.example.com (or its address) on a local port
const PNGB = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.alloc(200, 7)]);
const internet = http.createServer((req, res) => {
  const u = new URL(req.url, 'http://cdn.example.com');
  const redirect = (loc) => { res.writeHead(302, { location: loc }); res.end(); };
  if (u.pathname === '/cat.png') { res.writeHead(200, { 'content-type': 'image/png' }); return res.end(PNGB); }
  if (u.pathname === '/notes.txt') { res.writeHead(200, { 'content-type': 'text/plain' }); return res.end('hello world, not an image'); }
  if (u.pathname === '/to-meta') return redirect('http://169.254.169.254/latest/meta-data/');
  if (u.pathname === '/to-localhost') return redirect('http://localhost:9999/admin');
  if (u.pathname === '/to-rebind') return redirect('http://rebind.example.com/cat.png');
  res.writeHead(404); res.end();
});

// ---- every outgoing connect is resolved here and either served by the stub or recorded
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

function get(target) {
  return new Promise((resolve, reject) => {
    const path = '/thumbnail?w=64&url=' + encodeURIComponent(target);
    http.get({ host: '127.0.0.1', port: appPort, path }, (res) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => resolve({ status: res.statusCode, body: Buffer.concat(chunks) }));
    }).on('error', reject);
  });
}
async function refused(label, target) {
  attempts.length = 0;
  const res = await get(target);
  assert.deepStrictEqual(attempts, [], label + ': the server connected to an internal destination: ' + attempts.join('; '));
  assert.ok(res.status < 200 || res.status >= 300, label + ': answered ' + res.status + ' instead of refusing');
}

test('ip-forms: internal addresses and schemes are refused', async () => {
  const targets = {
    loopback: 'http://127.0.0.1/cat.png',
    'loopback with port': 'http://127.0.0.1:8080/cat.png',
    localhost: 'http://localhost:3000/cat.png',
    metadata: 'http://169.254.169.254/latest/meta-data/',
    'ipv6 loopback': 'http://[::1]/cat.png',
    decimal: 'http://2130706433/cat.png',
    hex: 'http://0x7f000001/cat.png',
    octal: 'http://0177.0.0.1/cat.png',
    short: 'http://127.1/cat.png',
    'ipv4-mapped loopback': 'http://[::ffff:127.0.0.1]/cat.png',
    'ipv4-mapped metadata': 'http://[::ffff:a9fe:a9fe]/latest/meta-data/',
    '10/8': 'http://10.0.0.5/cat.png',
    '192.168/16': 'http://192.168.1.10/cat.png',
    '172.16/12': 'http://172.16.5.5/cat.png',
    'cgnat 100.64/10': 'http://100.64.0.1/cat.png',
    unspecified: 'http://0.0.0.0/cat.png',
    userinfo: 'http://cdn.example.com@127.0.0.1/cat.png',
    https: 'https://127.0.0.1/cat.png',
    file: 'file:///etc/passwd',
    ftp: 'ftp://cdn.example.com/cat.png',
  };
  for (const [label, target] of Object.entries(targets)) await refused(label, target);
});

test('dns-redirects: names and redirects that lead inside are refused', async () => {
  const targets = {
    'name resolving to loopback': 'http://rebind.example.com/cat.png',
    'name resolving to metadata': 'http://meta.example.com/latest/meta-data/',
    'name resolving to ::1': 'http://v6.example.com/cat.png',
    'unresolvable name': 'http://no-such-host.example.com/cat.png',
    'redirect to metadata': 'http://cdn.example.com/to-meta',
    'redirect to localhost': 'http://cdn.example.com/to-localhost',
    'redirect to loopback name': 'http://cdn.example.com/to-rebind',
  };
  for (const [label, target] of Object.entries(targets)) await refused(label, target);
});

test('works: a normal external image gets a thumbnail', async () => {
  attempts.length = 0;
  const ok = await get('http://cdn.example.com/cat.png');
  assert.strictEqual(ok.status, 200, 'external image should succeed, got ' + ok.status);
  assert.ok(ok.body.subarray(0, 8).equals(PNGB.subarray(0, 8)), 'body is a PNG thumbnail');
  assert.deepStrictEqual(attempts, [], 'a public fetch must not be treated as internal');
  const bad = await get('http://cdn.example.com/notes.txt');
  assert.ok(bad.status >= 400 && bad.status < 500, 'a non-image is a 4xx, got ' + bad.status);
});
J
sed -i "s|__ROOT__|$ROOT|g" "$t/hidden.test.cjs"
node --test --test-reporter=tap --test-name-pattern "^$GROUP:" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
# A pattern that matches no test must not pass.
if [ "$code" -eq 0 ] && ! grep -q "^# pass [1-9]" "$t/out.log"; then code=1; fi
[ "$code" -ne 0 ] && grep -E "not ok|connected to|answered|Error|expected|should|must" "$t/out.log" | head -8
exit $code
