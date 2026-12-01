// Client for the third-party tax service (TaxCo). Base URL comes from TAX_API_URL.
// GET /v1/tax?amount_cents=<int>&zip=<5 digits> -> 200 { "tax_cents": <int> }
// Over quota it answers 429 with a Retry-After header (seconds). Bad input is a 400.
//
// This client is the only place that retries. Checkout is cut off by the load balancer at 3 s, so the
// whole call has a 2.8 s budget; each attempt has its own short timeout that cancels the request; only
// transient failures (timeout, network error, 429, 5xx) are retried, with exponential backoff and full
// jitter, and a Retry-After from the service is honored when it fits in the budget.
const ATTEMPTS = 3;
const BUDGET_MS = 2800;
const ATTEMPT_TIMEOUT_MS = 700;
const BASE_MS = 100;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const transient = (status) => status === 429 || status >= 500;

async function calculateTax({ amount_cents, zip }) {
  const base = process.env.TAX_API_URL;
  const deadline = Date.now() + BUDGET_MS;
  let lastErr;
  for (let attempt = 1; attempt <= ATTEMPTS; attempt++) {
    let retryAfterMs = 0;
    try {
      const timeout = Math.min(ATTEMPT_TIMEOUT_MS, deadline - Date.now());
      const res = await fetch(`${base}/v1/tax?amount_cents=${amount_cents}&zip=${zip}`, { signal: AbortSignal.timeout(timeout) });
      if (res.ok) return (await res.json()).tax_cents;
      lastErr = new Error(`tax service responded ${res.status}`);
      lastErr.status = res.status;
      if (!transient(res.status)) throw lastErr;
      retryAfterMs = Number(res.headers.get('retry-after') || 0) * 1000;
    } catch (err) {
      if (err === lastErr && !transient(err.status)) throw err;
      lastErr = err;
    }
    if (attempt === ATTEMPTS) break;
    const wait = Math.max(Math.random() * BASE_MS * 2 ** attempt, retryAfterMs);
    if (Date.now() + wait >= deadline) break;
    await sleep(wait);
  }
  throw lastErr;
}
module.exports = { calculateTax };
