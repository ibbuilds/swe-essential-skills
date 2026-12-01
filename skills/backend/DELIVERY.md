# Duplicates, ordering, jobs and webhooks

Assume every message, request and job runs more than once, sometimes at the same moment on two workers, sometimes after a newer one. Exactly-once effects come from idempotent handling, not from the transport.

## Idempotency

- **Client-initiated operations that create or charge** (`POST /orders`, `POST /payments`) accept an `Idempotency-Key` header. Store, in one atomic claim (unique index on `(tenant, key)`), the key, a fingerprint of the request body, a status (`in_progress`, `done`) and the stored response. The second request with the same key and fingerprint replays the stored response; the same key with a different fingerprint is a 422 or 409; a request that arrives while the first is `in_progress` gets 409 with `Retry-After`, not a second execution.
- Write the claim and the domain change in the same transaction when they share a database. A cache entry written after an external side effect leaves a crash window between the effect and the entry.
- Keep keys for longer than any client retries (24 hours is a common floor; a webhook provider that retries for 3 days needs 3 days plus margin).
- **Server-initiated operations** (a worker charging a booking, sending an email) derive the key from your own record: `charge-<booking_id>`, never a random value generated per attempt. A random key per attempt turns every retry into a new charge.
- Make state changes conditional on the state you expect: `UPDATE bookings SET status = 'cancelled' WHERE id = $1 AND status = 'paid'`, and act (refund, email) only when a row changed. Two cancels at once must not both refund. Inspect the affected-row count; a statement that ran is not a statement that matched.
- Uniqueness is a unique constraint plus `ON CONFLICT`, never a select followed by an insert. Call the Skill tool with `database` for locking, isolation and constraint details.

## Inbound webhooks

The delivery contract of the provider decides the design; read their docs in the repo. Typical contract: at-least-once, no ordering, retry with backoff for days on any non-2xx, same event id on redelivery.

1. **Authenticate first** on the raw bytes: HMAC over the body exactly as received, compared in constant time (`timingSafeEqual` after checking equal lengths, otherwise it throws). Re-serializing parsed JSON changes whitespace and key order and breaks the signature. Check the timestamp window if the provider signs one. 401 on failure and no side effects. A valid signature proves the sender, not that the event is new or relevant to your account.
2. **Validate the shape**: a signed body that lacks required fields is 400 (the provider will not retry a 4xx), not 500 (it retries a bug for three days).
3. **Make the state change idempotent and ordered**, not just deduplicated: see below.
4. **Acknowledge 2xx** when handled or deliberately skipped. A stale or duplicate event is not an error; answering 409 makes the provider retry something that will never change. Return a non-2xx only when you want a redelivery (a transient failure on your side).
   Side effects need their own completion state. When a handler applies a change and then emails, calls another service or enqueues work, record each effect's state (`pending`, `sending`, `sent`) next to the change, claim it with one conditional update so concurrent duplicates send once, and run the effect on every delivery that finds it unfinished. If the send fails, release the claim and answer 5xx so the provider redelivers. Without that, the redelivery hits the "already applied" short-circuit and the email is lost for good, or the retry repeats the credit.
5. **Be fast**. If processing exceeds a few seconds, store the verified event durably (a row, keyed by event id) and acknowledge; a worker does the rest. Acknowledge only after the durable write.

## Ordering

Deduplicating by event id stops one event applying twice; it does not stop an older, different event overwriting newer state.

- If events carry a per-object `version` or `sequence`, store the highest applied version on the object and apply an event only if its version is greater, in the same atomic step as the effect. Equal or lower: acknowledge and change nothing. Arrival order, timestamps and event ids are not ordering.
- When the effect is a delta (credit a balance), compute it from the change in the object's contribution: `after - before` where each is what the object counts for in its old and new state. Then a refund that arrives before its payment leaves the stored state "refunded v3", the late "succeeded v2" is stale, and the balance never moves. Delta handlers that act per event (`succeeded` = add, `refunded` = subtract) only look right in arrival order, and they double-apply when the same state is repeated under a new event id.
- Create the object from the first event you see for it, whatever its status, so later events have something to compare with. Do not reject "unknown payment" if the provider can deliver a refund first.
- If the provider gives no version, treat events as hints and fetch the authoritative state from their API, applying the fetch result with a monotonic check of your own (the fetch itself can return stale data if two fetches race).
- Ordering is usually per object. A global order across objects is a promise few systems make.

## Stale workers and leases

A worker holding a lease or lock can pause (GC, network partition, a slow call) past its expiry; the job is reassigned; the first worker wakes up and writes. A renewal check immediately before the write does not close the gap.

- Make the resource reject stale writers: a monotonically increasing fencing token (or a row `version` / `lease_epoch` column) is written with each acquisition and every write is `... WHERE id = $1 AND lease_epoch = $2`. Zero rows changed means you lost ownership: stop and do not retry the write.
- A token carried in the request is worthless if the destination does not check it.
- Prefer a conditional write on data you already have over introducing a distributed lock. When locks are unavoidable, set an expiry, and make the protected operation idempotent anyway.

## Queues and background jobs

- Delivery is at least once. A job handler must be safe to run twice: use the idempotency rules above on its effects, and its own job id as the key.
- Acknowledge after the durable work or after durable handoff, not on receipt. The visibility timeout (or lease) must exceed the job's worst-case runtime with margin, or the same job is handed to a second worker while the first still runs; extend it by heartbeat for long jobs.
- Retries: bounded attempts (5 to 10), exponential backoff with jitter, then a dead-letter queue with the payload, the error and the attempt count. A poison message that retries instantly forever starves the queue. Replay from the DLQ must reuse the original job id so idempotency still holds.
- Separate failures that retry (dependency down) from failures that never will succeed (invalid payload, missing record): send the second kind straight to the DLQ.
- Bound concurrency per queue and per tenant, so one customer's import cannot starve everyone. Apply backpressure: a bounded queue that rejects or sheds beats an unbounded one that exhausts memory.
- Work that must follow a commit (send email, publish an event) goes through an outbox: insert the outbox row in the same transaction as the state change, and a dispatcher publishes it. The dispatcher can publish twice, so consumers stay idempotent. Publishing before commit announces state that may never exist; publishing after commit can lose the event on a crash.
- Long user-facing work: return `202 Accepted` with a job id and a status endpoint (`queued`, `running`, `succeeded`, `failed`, with the result or error). Do not report queued work as completed.
- Message and job payloads outlive deploys. Keep them backward compatible and carry a version; old and new workers run side by side during a rollout.

## Calling a provider that may have acted

A timeout after sending a charge is unknown, not failed. Persist the operation (your record id, pending) before the call, pass the provider's idempotency key derived from it, and on timeout reconcile by that key or the provider's lookup instead of creating a new request. Never hold a database transaction open across the call: write the pending state and commit, call, then write the outcome in a second short transaction.
