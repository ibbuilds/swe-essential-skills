# Backend and service performance

First split time into waiting and working. A request that takes 900 ms with 20 ms of CPU is waiting: on queries, remote calls, a lock, a full pool, or a queue. A trace or a timer around each stage (admission, pool acquire, each downstream call, serialization, response write) shows where. Measure p50 and p95/p99; the tail is usually what users and timeouts feel.

## Round trips

- Count network and database calls per request. Each is milliseconds to tens of milliseconds, and they add up in a loop.
- Make independent calls concurrently (`Promise.all`, `asyncio.gather`, goroutines) when order and data do not depend on each other. Sequential awaits in a loop over independent items is the common waste. Bound the fan-out (see below).
- Batch: one call with many ids instead of many calls with one. Check that the downstream API offers it; otherwise add it there.
- Avoid chatty protocols across a network boundary; return what the caller needs in one response.
- Reuse connections: keep-alive, HTTP/2, a shared client instead of a new client per request, a pool for the database.

## Caching

Cache what is expensive to produce and read much more often than it changes. Caching a cheap call adds a hop and a staleness bug for nothing.

- **Key correctness.** The key must include everything that changes the answer: tenant, user or permission set, locale, version, query parameters. A response that depends on who asks, cached under the document id alone, leaks data between users.
- **Invalidation.** Pick one deliberately: a short TTL when stale data is acceptable; explicit invalidation on write; or a version in the key so old entries just stop being read (immutable, version-addressed data needs no invalidation). A fill that started before an invalidation must not publish its old value afterwards; use a version check or generation counter.
- **Stampede.** When a hot entry expires, many requests recompute it at once. Coalesce concurrent misses into one load (single-flight), add jitter to TTLs, or serve stale while refreshing where stale is acceptable.
- **Bounds.** Every in-process cache has a maximum size and an eviction policy; an unbounded Map is a leak.
- **Negative results.** Cache "not found" with a short TTL when misses are frequent and expensive.
- Test cold start, expiry, eviction and a permission change, not just a warm hit.

## Concurrency limits

- 50,000 remote calls are not 50,000 simultaneous tasks. Use a bounded worker pool or semaphore sized to the downstream limit and your own memory (start with 10 to 50 and measure), and propagate backpressure upstream.
- Track total time, p99, error and retry rate, open sockets and memory while tuning. More concurrency that raises throughput but overloads a dependency is not a win.
- Retry only idempotent calls, with a timeout on every call, exponential backoff and jitter, and a retry budget. Retries multiply load during an outage.
- CPU-bound work on an event loop (JSON of large payloads, hashing, regex backtracking, image processing) blocks every request: move it to a worker thread or process, or make it incremental. Making a function `async` does not move blocking work off the loop.

## Streaming and payload size

- Stream large responses and files instead of buffering them: read, transform and write in chunks. Confirm the consumer does not collect everything anyway.
- Process large inputs incrementally (line by line, row cursor) with bounded buffers. Preserve ordering, error handling, cancellation and cleanup of handles.
- Compress responses (gzip or brotli) above about 1 KB for text and JSON. Return only needed fields. Paginate lists.
- Serialization cost counts: avoid repeated `JSON.parse(JSON.stringify(x))` deep copies in loops; parse once at the boundary.

## Work placement

- Move work that the user does not wait for to a queue or background job (emails, thumbnails, reports), with idempotency and retries.
- Precompute on write when reads are far more frequent than writes and the staleness is acceptable.
- Do per-request work once per process when it does not change: compile regexes, parse config, build lookup maps.

## Load testing honestly

- A closed-loop client that waits for each response lowers the offered load exactly when the service slows, which hides queueing. Use a fixed arrival rate when testing capacity.
- Warm up first (JIT, caches, connection pools); alternate baseline and candidate runs; report median and range of 5 or more runs.
- Watch the load generator: if it saturates first, you measured the generator.
- Test against realistic data and concurrency, and a safe environment; do not load a shared system beyond what is authorized.
