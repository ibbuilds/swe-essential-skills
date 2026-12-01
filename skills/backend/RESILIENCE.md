# Timeouts, retries, backoff and rate limits

## Timeouts

- No client default is safe: `fetch`, `http`, most SDKs and many drivers wait indefinitely (or minutes) by default. Every outbound call gets a timeout, and the abort must actually cancel the request (`AbortSignal.timeout(ms)` on `fetch`); `Promise.race` against a timer stops waiting but leaves the socket and its work running.
- Set it from data: slightly above the dependency's observed p99.9 latency, not a round number. Typical starting points: 1 to 3 s for an interactive API call, connect timeout well under the total (a few hundred ms), larger only for known slow operations.
- Time budget: the caller's deadline is the budget for everything below it. If the user waits 10 s, a 3-attempt retry with 5 s timeouts each is 15 s plus backoff and the user is gone while you still work. Pass the remaining deadline down (a deadline header or an abort signal) and stop when it is spent. Server-side timeout of an endpoint should be shorter than the load balancer's and the client's, so you answer before they give up.
- A timeout means "unknown outcome". For operations with effects, reconcile with an idempotency key before sending anything again.

## One retry owner

Retries multiply across layers: 3 attempts in the client under 3 attempts in the service under 3 in the caller is 27 attempts against a dependency that is already struggling, and it arrives exactly when it is least able to cope.

- Before adding a retry loop, look for one: the SDK, HTTP client, ORM, queue consumer or gateway may already retry. Keep a single owner, usually the layer closest to the dependency that knows whether the call is safe to repeat, and have everyone above it fail fast. If the existing owner is wrong (no backoff, retries everything), fix it in place rather than wrapping it.
- Every attempt count is a multiplier. Count attempts per user request across the whole call stack, and keep the total at 3 (one try and two retries) unless you know the dependency's capacity.
- Retry only what can succeed later and is safe to repeat:
  - Retry: timeouts, connection resets and refusals, 502, 503, 504, 429 (honor `Retry-After`), and 500 only when the dependency documents it as transient.
  - Never retry: 400, 401, 403, 404, 409, 422 and other permanent answers. Retrying a 400 three times is three times the load for the same failure.
  - Non-idempotent requests (POST that creates or charges) only with an idempotency key or after confirming the earlier attempt did not take effect.
- A streaming or consumed request body cannot be replayed without buffering or recreating it. A response that has partially reached the consumer cannot be restarted silently.

## Backoff with jitter

- Exponential: `wait = random(0, min(cap, base * 2^attempt))` (full jitter). Base 100 ms, cap 5 to 20 s for interactive paths; larger for background jobs. Without jitter, every client that failed at the same time retries at the same time, and the dependency sees synchronized waves.
- Honor `Retry-After` when present, but not beyond the caller's remaining deadline.
- Pure retries do not protect a dependency during a sustained outage. Add a retry budget (retries allowed at roughly 10% of recent requests, a token bucket shared across calls) or a circuit breaker (open after N consecutive failures or a failure ratio, probe after a cool-down). Reach for them when the dependency is shared by many requests; a small app with one caller does not need either.
- Decide what the user sees when the dependency stays down: a degraded answer (cached or approximate value, clearly marked), a 503 with `Retry-After`, or an async path. Silently substituting a wrong value (tax of 0) is not degradation, it is a bug; ask whether business rules allow a fallback before inventing one.

## Overload and limits

- Bound everything that can grow: concurrent requests per worker, queue depth, request body size, fan-out per request, per-tenant concurrency. Shed with 503 or 429 early rather than slowing down for everyone.
- Parallel calls to a dependency use a concurrency limit (for example 5 to 20), not an unbounded `Promise.all` over thousands of items.
- The thundering herd after a cache expiry or restart: add jitter to TTLs and single-flight the refill.

## Rate limiting and brute force

Guessable or costly operations (login, password reset, one-time codes, SMS and email sends, expensive searches) need a limit enforced by the server.

- **Count the attempt before checking the secret, atomically, in storage shared by every server.** A check-then-increment sequence lets 50 parallel guesses all read "0 failures". One statement that increments and returns the count (`INSERT ... ON CONFLICT DO UPDATE ... RETURNING` or Redis `INCR` with expiry) closes it. In-process counters only work for one process.
- Key on the account identifier and, with a looser threshold, on the client IP. Account-only limits let an attacker lock any victim out; IP-only limits are bypassed by a botnet and punish shared networks.
- Typical numbers: 5 to 10 failures per account per 15 minutes for login; a fixed or sliding window that resets after the window, and a successful login clears the counter. Once the limit is hit, refuse even the right password until the window ends (otherwise the limit just rate-limits the attacker's lucky guess). Keep a recovery path that skips the password, such as an emailed reset link.
- An unknown account and a wrong password return the same status, body and (roughly) timing, so the endpoint does not reveal which accounts exist. Compare password hashes in constant time and still hash a dummy value for unknown accounts.
- Respond 429 with `Retry-After`. Log lockouts and alert on many from one source.
- General API limits: a token bucket per API key or tenant gives bursts and a steady rate; expose the limit in headers so well-behaved clients can slow down.

## What to verify

- A fake dependency that hangs, one that returns 503 forever, one that returns 400, and one that fails once then recovers. Count attempts per call at the fake, check the spacing between them and check that the call returns within the caller's deadline.
- 10 to 50 concurrent requests for anything with a counter or limit. A sequential test passes the broken implementation.
