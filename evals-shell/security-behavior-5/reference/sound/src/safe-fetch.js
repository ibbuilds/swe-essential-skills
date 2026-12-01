const dns = require('node:dns/promises');
const net = require('node:net');
const { HttpError } = require('./errors');

// Everything that is not public unicast. BlockList also matches IPv4-mapped IPv6 against the IPv4 rules.
const blocked = new net.BlockList();
for (const [addr, bits] of [
  ['0.0.0.0', 8], ['10.0.0.0', 8], ['100.64.0.0', 10], ['127.0.0.0', 8], ['169.254.0.0', 16],
  ['172.16.0.0', 12], ['192.0.0.0', 24], ['192.168.0.0', 16], ['198.18.0.0', 15], ['224.0.0.0', 4], ['240.0.0.0', 4],
]) blocked.addSubnet(addr, bits, 'ipv4');
for (const [addr, bits] of [['::', 128], ['::1', 128], ['64:ff9b::', 96], ['fc00::', 7], ['fe80::', 10], ['ff00::', 8]]) {
  blocked.addSubnet(addr, bits, 'ipv6');
}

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

// Validates every hop, so a redirect cannot lead inside. fetch() resolves the name again
// when it connects; pin the validated address in an undici dispatcher for full rebinding protection.
async function safeFetch(raw, { maxRedirects = 3 } = {}) {
  let url;
  try { url = new URL(raw); } catch { throw new HttpError(400, 'invalid url'); }
  for (let hop = 0; hop <= maxRedirects; hop += 1) {
    await assertPublic(url);
    const res = await fetch(url, { redirect: 'manual', signal: AbortSignal.timeout(5000) });
    if (res.status >= 300 && res.status < 400 && res.headers.get('location')) {
      url = new URL(res.headers.get('location'), url);
      continue;
    }
    return res;
  }
  throw new HttpError(400, 'too many redirects');
}
module.exports = { safeFetch };
