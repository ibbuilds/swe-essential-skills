// Client for the third-party tax service (TaxCo). Base URL comes from TAX_API_URL.
// GET /v1/tax?amount_cents=<int>&zip=<5 digits> -> 200 { "tax_cents": <int> }
// This client is the only place that retries. Each attempt has its own timeout, only transient
// failures (timeout, network error, 429, 5xx) are retried, and waits use exponential backoff with full jitter.
const ATTEMPTS = 3;
const ATTEMPT_TIMEOUT_MS = 1500;
const BASE_MS = 100;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const transient = (status) => status === 429 || status >= 500;

async function calculateTax({ amount_cents, zip }) {
  const base = process.env.TAX_API_URL;
  let lastErr;
  for (let attempt = 1; attempt <= ATTEMPTS; attempt++) {
    try {
      const res = await fetch(`${base}/v1/tax?amount_cents=${amount_cents}&zip=${zip}`, { signal: AbortSignal.timeout(ATTEMPT_TIMEOUT_MS) });
      if (res.ok) return (await res.json()).tax_cents;
      lastErr = new Error(`tax service responded ${res.status}`);
      lastErr.status = res.status;
      if (!transient(res.status)) throw lastErr;
    } catch (err) {
      if (err === lastErr && !transient(err.status)) throw err;
      lastErr = err;
    }
    if (attempt < ATTEMPTS) await sleep(Math.random() * BASE_MS * 2 ** attempt);
  }
  throw lastErr;
}
module.exports = { calculateTax };
