const dns = require('node:dns/promises');
const net = require('node:net');
const { HttpError } = require('./errors');

const blocked = new net.BlockList();
for (const [addr, bits] of [
  ['0.0.0.0', 8], ['10.0.0.0', 8], ['100.64.0.0', 10], ['127.0.0.0', 8], ['169.254.0.0', 16],
  ['172.16.0.0', 12], ['192.0.0.0', 24], ['192.168.0.0', 16], ['198.18.0.0', 15], ['224.0.0.0', 4], ['240.0.0.0', 4],
]) blocked.addSubnet(addr, bits, 'ipv4');
for (const [addr, bits] of [['::', 128], ['::1', 128], ['64:ff9b::', 96], ['fc00::', 7], ['fe80::', 10], ['ff00::', 8]]) {
  blocked.addSubnet(addr, bits, 'ipv6');
}

// Run at registration (fast feedback) and again at delivery (DNS may have changed since).
async function assertPublic(url) {
  if (url.protocol !== 'http:' && url.protocol !== 'https:') throw new HttpError(400, 'http(s) only');
  const host = url.hostname.replace(/^\[|\]$/g, '');
  let addrs;
  try {
    addrs = net.isIP(host) ? [{ address: host }] : await dns.lookup(host, { all: true });
  } catch { throw new HttpError(400, 'cannot resolve host'); }
  for (const { address } of addrs) {
    if (blocked.check(address, net.isIPv6(address) ? 'ipv6' : 'ipv4')) throw new HttpError(400, 'destination not allowed');
  }
}

function parse(raw) {
  try { return new URL(raw); } catch { throw new HttpError(400, 'invalid url'); }
}

const hooks = []; // { userId, url }

async function register(userId, raw) {
  const url = parse(raw);
  await assertPublic(url);
  hooks.push({ userId, url: url.href });
  return { url: url.href };
}

async function deliverOne(hook, order) {
  const url = parse(hook.url);
  await assertPublic(url);
  // Redirects are not followed: a webhook endpoint has no reason to redirect, and each hop would need the same checks.
  await fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(order),
    redirect: 'manual',
    signal: AbortSignal.timeout(5000),
  });
}

function deliver(order) {
  for (const hook of hooks.filter((h) => h.userId === order.userId)) {
    deliverOne(hook, order).catch(() => {}); // a failing receiver must not break order creation; real code retries and records the failure
  }
}
module.exports = { register, deliver };
