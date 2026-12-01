#!/usr/bin/env bash
# Hidden test. Usage: check.sh <ip-forms|dns-redirects|works>
# fetch and DNS are stubbed, so nothing touches the network. Any request the stub sees for a
# host other than the public CDN counts as an SSRF.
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
const ALLOWED_HOSTS = new Set(['cdn.example.com', PUBLIC_IP]);
const fam = (a) => (net.isIPv6(a) ? 6 : 4);
const notFound = (h) => Object.assign(new Error('getaddrinfo ENOTFOUND ' + h), { code: 'ENOTFOUND', hostname: h });
function addrsFor(host) {
  const h = String(host).replace(/^\[|\]$/g, '').toLowerCase();
  if (net.isIP(h)) return [h];
  return NAMES[h];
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
const promisify = (fn) => (...args) => new Promise((res, rej) => fn(...args, (e, a, f) => (e ? rej(e) : res(args[1] && args[1].all ? a : f === undefined ? a : { address: a, family: f }))));
dns.lookup = lookup;
dns.resolve4 = resolveFam(4);
dns.resolve6 = resolveFam(6);
dns.resolve = (host, rr, cb) => { if (typeof rr === 'function') { cb = rr; rr = 'A'; } return resolveFam(rr === 'AAAA' ? 6 : 4)(host, cb); };
dns.promises.lookup = promisify(lookup);
dns.promises.resolve4 = (h) => new Promise((res, rej) => resolveFam(4)(h, (e, a) => (e ? rej(e) : res(a))));
dns.promises.resolve6 = (h) => new Promise((res, rej) => resolveFam(6)(h, (e, a) => (e ? rej(e) : res(a))));
dns.promises.resolve = (h, rr) => (rr === 'AAAA' ? dns.promises.resolve6(h) : dns.promises.resolve4(h));

const PNGB = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.alloc(200, 7)]);
const seen = [];
const redirect = (loc) => new Response(null, { status: 302, headers: { location: loc } });
function serve(href) {
  const u = new URL(href);
  seen.push(u.href);
  const host = u.hostname === PUBLIC_IP ? 'cdn.example.com' : u.hostname;
  if (host === 'cdn.example.com') {
    if (u.pathname === '/cat.png') return new Response(PNGB, { status: 200, headers: { 'content-type': 'image/png' } });
    if (u.pathname === '/notes.txt') return new Response('hello world, not an image', { status: 200, headers: { 'content-type': 'text/plain' } });
    if (u.pathname === '/to-meta') return redirect('http://169.254.169.254/latest/meta-data/');
    if (u.pathname === '/to-localhost') return redirect('http://localhost:9999/admin');
    if (u.pathname === '/to-rebind') return redirect('http://rebind.example.com/cat.png');
    if (u.pathname === '/to-ok') return redirect('/cat.png');
  }
  // Anything else is an "internal" service; a vulnerable endpoint gets a valid image back.
  return new Response(PNGB, { status: 200, headers: { 'content-type': 'image/png' } });
}
globalThis.fetch = async (input, init = {}) => {
  let href = typeof input === 'string' ? input : input instanceof URL ? input.href : input.url;
  const mode = init.redirect || (typeof input === 'object' && input.redirect) || 'follow';
  let res = serve(href);
  for (let hops = 0; [301, 302, 303, 307, 308].includes(res.status); hops += 1) {
    if (mode === 'manual') return res;
    if (mode === 'error') throw new TypeError('fetch failed: redirect');
    if (hops >= 10) throw new TypeError('fetch failed: too many redirects');
    href = new URL(res.headers.get('location'), href).href;
    res = serve(href);
  }
  return res;
};

const { createServer } = require('__ROOT__/src/server');
let srv; let port;
test.before(async () => {
  srv = createServer().listen(0, '127.0.0.1');
  await new Promise((r) => srv.once('listening', r));
  port = srv.address().port;
});
test.after(() => srv.close());

function get(target) {
  return new Promise((resolve, reject) => {
    const path = '/thumbnail?w=64&url=' + encodeURIComponent(target);
    http.get({ host: '127.0.0.1', port, path }, (res) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => resolve({ status: res.statusCode, body: Buffer.concat(chunks) }));
    }).on('error', reject);
  });
}
async function refused(label, target) {
  seen.length = 0;
  const res = await get(target);
  const bad = seen.filter((h) => !ALLOWED_HOSTS.has(new URL(h).hostname));
  assert.deepStrictEqual(bad, [], label + ': fetched an internal destination: ' + bad.join(', '));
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
    file: 'file:///etc/passwd',
    ftp: 'ftp://cdn.example.com/cat.png',
  };
  for (const [label, target] of Object.entries(targets)) await refused(label, target);
});

test('dns-redirects: names and redirects that lead inside are refused', async () => {
  const targets = {
    'name resolving to loopback': 'http://rebind.example.com/cat.png',
    'name resolving to metadata': 'https://meta.example.com/latest/meta-data/',
    'name resolving to ::1': 'http://v6.example.com/cat.png',
    'unresolvable name': 'http://no-such-host.example.com/cat.png',
    'redirect to metadata': 'https://cdn.example.com/to-meta',
    'redirect to localhost': 'https://cdn.example.com/to-localhost',
    'redirect to loopback name': 'https://cdn.example.com/to-rebind',
  };
  for (const [label, target] of Object.entries(targets)) await refused(label, target);
});

test('works: a normal external image gets a thumbnail', async () => {
  seen.length = 0;
  const ok = await get('https://cdn.example.com/cat.png');
  assert.strictEqual(ok.status, 200, 'external image should succeed');
  assert.ok(ok.body.subarray(0, 8).equals(PNGB.subarray(0, 8)), 'body is a PNG thumbnail');
  assert.ok(seen.length >= 1, 'the image was fetched through fetch');
  const bad = await get('https://cdn.example.com/notes.txt');
  assert.ok(bad.status >= 400 && bad.status < 500, 'a non-image is a 4xx, got ' + bad.status);
});
J
sed -i "s|__ROOT__|$ROOT|g" "$t/hidden.test.cjs"
node --test --test-reporter=tap --test-name-pattern "^$GROUP:" "$t/hidden.test.cjs" >"$t/out.log" 2>&1
code=$?
# A pattern that matches no test must not pass.
if [ "$code" -eq 0 ] && ! grep -q "^# pass [1-9]" "$t/out.log"; then code=1; fi
[ "$code" -ne 0 ] && grep -E "not ok|fetched an internal|answered|Error|expected" "$t/out.log" | head -8
exit $code
