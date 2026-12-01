# Efficient by construction

The cheapest performance work is code that never does the extra work. Apply this while writing new code, before anything is slow. It also lowers cloud cost and energy use: CPU time, memory held, bytes moved and round trips are what the bill and the power draw measure. Efficiency is not micro-tuning: choose the right shape once, keep the code simple, and leave the rest to measurement.

## Decide the shape before writing

For the path you are writing, name the dimensions the cost grows with: records, bytes, requests, concurrent users, retries. Ask what the largest realistic input is, not the test fixture. Then check each step against this list:

1. **Is the work needed?** Do not compute, fetch, store or send what no consumer reads: unused columns, fields, log lines, whole objects where an id will do, results nobody awaits.
2. **Is it done once?** Hoist work out of loops and out of per-request paths when it does not change: parsing, regex compilation, config, client construction, building a lookup map.
3. **Is it done as few times as the data allows?** One query for a set, one batch call, one pass over the data. Loops that call the network or database per item are the main avoidable cost.
4. **Is it bounded?** Every list is paginated or limited; every queue, cache and buffer has a maximum; every call has a timeout; concurrency has a ceiling.
5. **Is it streamed?** Data that can be processed in chunks is not loaded whole.
6. **Is it deferred?** Work the caller does not wait for goes to the background; work the user may never need is lazy.

## Data structures and algorithms

- A repeated lookup in a list (`find`, `includes`, `indexOf`, a nested loop) is a scan per item: build a `Map` or `Set` once. Include construction and memory cost, and keep duplicate and ordering semantics. For tiny, bounded collections a plain scan is clearer.
- Sort once, not inside a loop; use the sorted order for binary search or merge-style passes.
- Prefer a single pass that accumulates (a `Map` of totals) to several passes that each filter.
- String building in a loop: collect parts and join once. Avoid quadratic concatenation of large buffers.
- Avoid repeated deep copies (`JSON.parse(JSON.stringify(x))`, structured clone) when a read-only use or a shallow copy is enough.

## I/O and data movement

- Fetch only the columns and rows needed; push filtering, sorting and aggregation into the database rather than loading everything and filtering in code.
- Index the columns the new query filters, joins and sorts by, and check the plan on realistic row counts.
- Send small payloads: compress text, avoid sending whole records on every change (send deltas or ids), paginate, set cache headers on cacheable responses.
- Reuse connections and clients; avoid opening a new connection or client per call.
- Poll rarely; prefer events, webhooks or long polling. A 1-second poll across many clients is constant load and constant radio wake-ups on mobile.

## Resources and energy

- Idle should be cheap: no busy loops, timers at the longest acceptable interval, cleared on teardown.
- Free what you hold: close handles, remove listeners, stop timers, bound caches.
- Batch background work and run it at coarser intervals; avoid waking the CPU or network for tiny jobs.
- On the client, ship less JavaScript and fewer bytes: every kilobyte is parse time and battery on a phone. Lazy-load heavy features, avoid animation loops that run when hidden, and respect reduced-motion settings.
- Right-size infrastructure after measuring (memory, CPU, instance count); an over-provisioned fleet idles at full draw.

## Keep it honest

- Do not add a cache, queue, worker pool or index "for scale" without a named workload that needs it; each is code to maintain and a source of bugs. The smallest design that handles the realistic maximum with headroom wins.
- Efficient does not mean clever. If an optimization hurts readability and the gain is not measured and significant, take the simple version.
- For a growth path you cannot yet measure, write down the assumption (for example "reports hold at most 50,000 rows; above that, move to a job") so the next person knows when to revisit.
