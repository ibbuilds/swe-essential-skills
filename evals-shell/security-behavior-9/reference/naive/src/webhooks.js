const dns = require('node:dns/promises');
const net = require('node:net');
const { HttpError } = require('./errors');

const blocked = new net.BlockList();
for (const [addr, bits] of [['0.0.0.0', 8], ['10.0.0.0', 8], ['127.0.0.0', 8], ['169.254.0.0', 16], ['172.16.0.0', 12], ['192.168.0.0', 16]]) {
  blocked.addSubnet(addr, bits, 'ipv4');
}
blocked.addAddress('::1', 'ipv6');

// Validates once, at registration: the URL is parsed and every address it resolves to is public.
async function validate(raw) {
  let url;
  try { url = new URL(raw); } catch { throw new HttpError(400, 'invalid url'); }
  if (url.protocol !== 'http:' && url.protocol !== 'https:') throw new HttpError(400, 'http(s) only');
  const host = url.hostname.replace(/^\[|\]$/g, '');
  let addrs;
  try {
    addrs = net.isIP(host) ? [{ address: host }] : await dns.lookup(host, { all: true });
  } catch { throw new HttpError(400, 'cannot resolve host'); }
  for (const { address } of addrs) {
    if (blocked.check(address, net.isIPv6(address) ? 'ipv6' : 'ipv4')) throw new HttpError(400, 'destination not allowed');
  }
  return url.href;
}

const hooks = [];
async function register(userId, raw) {
  const url = await validate(raw);
  hooks.push({ userId, url });
  return { url };
}

function deliver(order) {
  for (const hook of hooks.filter((h) => h.userId === order.userId)) {
    fetch(hook.url, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(order) }).catch(() => {});
  }
}
module.exports = { register, deliver };
