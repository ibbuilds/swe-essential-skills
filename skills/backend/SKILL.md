---
name: backend
description: 'Services and APIs that stay correct under other tenants, duplicates, retries and slow dependencies. Use when adding or changing an endpoint, webhook handler, queue consumer, background job, outbound call to another service, login or rate limit, response shape, error format, pagination or a shipped API contract, even when the handler looks like a few lines or the repo already has a helper that fetches by id. For schemas, queries and transactions use database; for threat modelling use security.'
metadata:
  type: technique
---

**Backend work** is right when it holds for the callers you did not plan for: another tenant, a duplicate, a retry, a slow dependency, an old client. Open the neighbouring route first and reuse its auth, validation, error shape and test setup. Read any provider or service docs in the repo (delivery guarantees, ordering, timeouts, rate limits) before designing.

## Checks

Run each one the change touches. Done when a test or request exercises it.

1. **Which caller, which row.** Put the tenant in the same `WHERE` that fetches or changes the row. Another tenant's row answers exactly like a missing one (404, same body). An existing by-id helper often has no caller to scope by, so check it before reuse. Return named fields, never a raw row. Read [CONTRACTS.md](CONTRACTS.md).
2. **Bad input is a 4xx.** Validate ids, types, ranges and sizes before the query: a malformed uuid reaches the driver and becomes a 500. One error shape for every failure, page size capped (say 100), unique tiebreaker in the sort. Guessable or costly operations (login, codes, SMS) count the attempt atomically in shared storage before checking the secret. See [RESILIENCE.md](RESILIENCE.md).
3. **Same message twice, at once, or late.** Webhooks, queue messages and client retries are at-least-once and unordered. Dedupe with a unique key or an atomic claim, never select then insert. Order with the source's version, applied in the same atomic step as the effect; compute balance changes as `after - before` of the object's contribution. A stale or duplicate event gets 2xx and changes nothing, except that it still finishes any unsent side effect (receipt email) the first delivery left behind. Verify signatures on the raw bytes. Read [DELIVERY.md](DELIVERY.md).
4. **Dependency slow or down.** Every outbound call has a per-attempt timeout that cancels the request and fits inside the caller's deadline. Look for an existing retry before adding one: one owner, about 3 attempts in total, only for timeouts, 429 and 5xx, with exponential backoff and jitter, and a 400 tried once. Read [RESILIENCE.md](RESILIENCE.md).
5. **Old clients, big responses.** Shipped contracts change by addition; removals follow add, migrate callers, deprecate with a date, remove. Cap and stream large results; one query per list, not per item. See [CONTRACTS.md](CONTRACTS.md).

Money, stock, counters and uniqueness also need transactions and constraints: Call the Skill tool with `database`. Authentication, secrets and SSRF: Call the Skill tool with `security`.

## Prove the failure path

A test that sends one valid request proves nothing here. Exercise the case that breaks the naive version:

- a valid id owned by another tenant, and malformed ids
- the same event 10 times concurrently, then reversed with newer versions first
- a fake dependency that hangs, answers 503 forever, answers 400, and fails once then recovers; count its attempts

<backend-report>
**Contract:** <routes or messages changed, errors, compatibility>
**Failure paths exercised:** <tenant, input, duplicate/order, dependency>, each with what happened
**Not covered:** <gap, or "none">
</backend-report>
