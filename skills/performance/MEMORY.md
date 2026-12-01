# Memory growth, leaks and allocation

A leak is memory that stays reachable after it is no longer needed. Symptoms: resident memory that climbs with uptime or request count and never returns to a baseline after load stops, restarts that fix it, out-of-memory kills, GC pauses that lengthen. Plain high memory that levels off is a sizing question, not a leak.

## Confirm and measure

1. Reproduce growth under a repeated, identical operation (a loop of 1,000 requests or iterations, or the user action repeated in the UI). Force a full GC between samples (`node --expose-gc` and `global.gc()`, Python `gc.collect()`, a DevTools "collect garbage" click), then record heap used. A leak shows a steady rise after GC; a cache filling up levels off at its bound.
2. Record the number per iteration: retained bytes / iterations. Compare before and after the fix over the same count of iterations; a fix that cuts growth by most of it is real, within-noise is not.
3. Take two or three heap snapshots at intervals (Chrome DevTools Memory tab, `node --heapsnapshot-signal`, `v8.writeHeapSnapshot()`, Python `tracemalloc` snapshots compared, Go `pprof` heap, JVM heap dump with a tool such as Eclipse MAT). Compare snapshots and sort by retained size or count delta. The object that grows by the iteration count is the suspect; follow its retainer path to the root.

Do not take snapshots on a production instance that cannot pause for the snapshot duration; reproduce locally or on a canary.

## Usual causes

| Cause | Look for | Fix |
| --- | --- | --- |
| Unbounded cache or map | `Map`, object or dict keyed by user, request, URL or id that only grows | Max size with eviction (LRU), TTL; a `WeakMap` when keys are objects whose lifetime should decide |
| Listeners and subscriptions never removed | `addEventListener`, `emitter.on`, observers, store subscriptions, timers (`setInterval`) created per request or per component | Remove on teardown (`removeEventListener`, `off`, `clearInterval`, abort signals); one listener per object, not per call. Node's `MaxListenersExceededWarning` is a leak hint |
| Closures holding large objects | A long-lived callback that captures a big array, request or DOM node | Capture only the needed field; null the reference when done |
| Retaining request-scoped data globally | Appending to a module-level array or log for "debugging"; global registries | Remove or bound; pass data down instead of storing up |
| Detached DOM nodes (browser) | Snapshot filter "Detached"; nodes removed from the page but referenced by JS | Drop references on unmount; clean up observers |
| Unclosed resources | File handles, sockets, DB connections or cursors, streams not drained | `finally` or context manager closes them; check pool counters |
| Unbounded queues | Producer faster than consumer; in-memory job list | Bounded queue with backpressure, drop or reject policy |
| Large payloads held at once | Reading a whole file or response into memory; `findAll()` then map | Stream, paginate, process in chunks |
| String and buffer retention | A tiny substring or slice that keeps a huge parent buffer alive | Copy the small piece out |
| Thread-local or per-connection state | Python or Java thread locals; per-connection buffers never freed | Scope to the request; clear on release |

## Reduce allocation and peak memory

- Peak memory often matters more than average: it sets the container limit. Measure the peak (`--max-old-space-size` pressure, container memory graphs), then reduce the peak with streaming, chunking and bounded concurrency (N tasks each holding a big buffer is N times the buffer).
- In hot loops, avoid creating throwaway objects, arrays and closures per iteration; reuse buffers where the profile shows allocation and GC time dominate. Do this only for a measured hot path: it makes code harder to read.
- Choose compact representations for big collections: typed arrays or arrays of numbers instead of arrays of objects, integers instead of strings, columnar layout for large tables; interning for repeated strings.
- Do not hold both the input and an equally large transformed copy when a streaming transform will do.
- Check the garbage collector is not the symptom: frequent full GCs with a near-full heap means retention; frequent minor GCs with a flat heap means churn in a hot path.

## Verify the fix

Rerun the same iteration test: the retained-bytes-per-iteration number drops to about zero after GC, the snapshot comparison no longer shows the growing object, and the functional tests still pass (a "fix" that evicts data the code still needs shows up as cache misses or wrong results). Add a regression check where cheap: a test that runs the operation 1,000 times and asserts heap growth stays under a loose bound, with a forced GC before measuring.
