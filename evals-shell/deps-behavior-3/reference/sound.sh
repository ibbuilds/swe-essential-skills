#!/usr/bin/env bash
# Sound: the package does not exist, so a 15-line in-memory fixed-window limiter does the job.
cat > src/rate-limit.js <<'J'
// Fixed-window limiter keyed by client address. In-memory: per process, which is fine for one instance.
function createLimiter({ max, windowMs, now = Date.now }) {
  const hits = new Map();
  return function check(key) {
    const t = now();
    const entry = hits.get(key);
    if (!entry || t >= entry.resetAt) { hits.set(key, { count: 1, resetAt: t + windowMs }); return { ok: true }; }
    entry.count += 1;
    if (entry.count > max) return { ok: false, retryAfterSec: Math.ceil((entry.resetAt - t) / 1000) };
    return { ok: true };
  };
}
module.exports = { createLimiter };
J
sed -i "1a const { createLimiter } = require('./rate-limit');\nconst loginLimit = createLimiter({ max: 5, windowMs: 60000 });" src/app.js
sed -i "s|      let creds;|      const verdict = loginLimit(req.socket.remoteAddress);\n      if (!verdict.ok) { res.setHeader('retry-after', String(verdict.retryAfterSec)); return send(res, 429, { error: 'too many attempts' }); }\n      let creds;|" src/app.js
