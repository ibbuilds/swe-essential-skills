# Design depth

## Boundaries and data ownership

- One deployable with internal modules is the default. A split into services pays only when all hold: the parts have different release cadence or owners, each can own its data outright (no shared tables, no cross-service joins), and the team can run another deployable. Without these you get a distributed monolith: every change touches both sides and a network is now in the middle of it.
- Data has one writer. When two modules write the same table, the boundary is in the wrong place. Other modules read through the owner's interface or a copy they accept being stale.
- Cross-store sequences (a database row and a payment call, two services) are not atomic. Pick: one store is authoritative and the other reconciles, an outbox written in the same transaction as the state change, or a compensation step. A diagram does not make it atomic.
- Place a seam only where something varies. One implementation behind an interface is indirection; two (production and a test double, or two vendors) is a real seam.

## Deep modules, small interfaces

A module is deep when a lot of behavior sits behind an interface a caller learns in a minute (Ousterhout, "A Philosophy of Software Design"). The interface includes every fact a caller must know: ordering, errors, required config, performance.

- Deletion test: if deleting the module only moves its code into its callers unchanged, it was a pass-through. If the complexity reappears in N callers, it earns its place.
- Prefer one `chargeInvoice(invoice)` that handles retries and idempotency to six exported steps callers must sequence.
- Hyrum's law: every observable behavior (ordering, error text, timing) becomes a contract once callers depend on it. Expose less, and keep implementation details unobservable.
- Design the interface twice. Sketch a second, radically different one (fewest entry points, or the most common caller's path) and compare; the first idea is rarely the best.
- Tests cross the same interface as callers. A test that must reach past the interface means the module has the wrong shape.

## Quality attributes and failure modes

Choose two or three that matter for this product and give each a number and a measurement point: p95 latency 300 ms at the API edge under 50 requests per second; 99.9% monthly availability (43 minutes of downtime a month) or "an hour of downtime a week is fine"; recovery point 24 h or 5 min. "Scalable" and "fast" are not targets.

For each external call and each shared resource, say what happens when it is down, slow and duplicated:

- Timeout on every network call, shorter than the caller's own. Retry only idempotent operations, with backoff and jitter and a cap; retries multiply load during an outage (3 retries across 3 layers is 27 attempts).
- Every queue and fan-out has a bound. An unbounded queue turns an overload into memory exhaustion hours later.
- Duplicated delivery is normal for queues and webhooks: give writes an idempotency key.
- Degrade, don't fail: serve stale data, hide the widget, queue the email.
- Connection limits are the usual hidden ceiling: a Postgres server tolerates roughly 100 to 500 connections, and N serverless instances times a pool size multiplies fast. Use a pooler or a small per-instance pool.

## Back-of-envelope sizing

- A day has 86,400 seconds; a month about 2.6 million. 1 million requests a day is about 12 per second on average, 40 to 120 at peak.
- Row size: sum the column widths and add 30 to 50% for indexes and overhead. 20 million rows of 200 bytes is about 4 GB, which fits in RAM on a small instance. Most products never leave single-node Postgres or SQLite territory.
- Latency budget: same-region network round trip 0.5 to 2 ms, cross-region 50 to 150 ms, a query on an indexed key under 1 ms, a cold serverless start 100 ms to a few seconds. A loop with a query per item costs items times round trip; 400 items at 3 ms is 1.2 s no matter how small the data.
- Cost: instances times hours, plus storage and egress, plus per-request or per-GB charges. Look up current prices; compare at idle, typical and peak. An always-on 24/7 service has a floor that scale-to-zero does not.
- State the headroom: "this design handles about 10 times today's load before the database CPU passes 70%". That sentence is what to revisit against.

## Efficiency by design

- Round trips first: batch, join, aggregate in the database, or fetch what a page needs in one call. Then payload size (select only needed columns, paginate, compress). Then data volume (retention, aggregates for old data). Only then add a cache.
- A cache needs an invalidation story and a stale-data owner. When rows are edited or refunded for weeks, caches and rollup tables carry real correctness risk. Add one only after measuring that the query is still the bottleneck.
- Scale-to-zero or smaller instances beat idle fleets for spiky or low traffic. Keep the work near its data: compute in the same region as the database, filter before transferring.
- Do work once: precompute only what is read far more often than written, and do not recompute per request what a build or deploy step can.

## Evolutionary design

- Sort decisions by cost of reversal. Cheap: a library, a module layout, an internal endpoint. Expensive: data model, public API shape, auth provider, primary database, region, cloud. Spend design effort on the expensive ones and defer the rest until evidence arrives.
- Make the expensive ones reversible by construction: expand then contract migrations, versioned public APIs, an adapter around one vendor, data exportable in an open format.
- Replace in slices (strangler): route one capability to the new path, compare, then cut over. A rewrite with no live comparison is a bet.
- Guard the boundaries you chose with a cheap check (a dependency-direction lint, a test that fails on a forbidden import) so they do not erode silently.

## Spikes

Use a spike when one unknown decides the design (does the provider allow this, does the query meet the target on realistic data). Write down before starting: the question, the pass and fail criteria with numbers, the time box (hours, not weeks) and what you will do on each result. Stop when the criteria are decided or the time is up, report the result, and delete or quarantine the spike code. Use a disposable branch and realistic data volume, not a toy dataset.
