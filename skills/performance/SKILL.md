---
name: performance
description: 'Performance work driven by measurement, and efficient code from the start. Use when the user says "make it faster", "too slow", "optimize", "speed up", "takes N seconds", "high latency", "slow query", "bundle too big", "Core Web Vitals", "memory keeps growing", or asks for code that handles large inputs, even when the bottleneck looks obvious or swapping a heavy library is an easy win. For a slowdown that began with a specific release use diagnose; for prompt quality use llm-feature.'
metadata:
  type: technique
---

**Performance work** changes code only against a measured bottleneck and a target, keeps a change only when it beats the noise and the output stays correct, and reports before and after.

## Process

1. **Pin the target.** Name the slow operation (endpoint, page, job, build, query), its current number and the goal. When the request names no operation ("the app feels slow"), ask which action is slow and how slow, list what you would measure, and make no edits yet. Done when all three are written down.
2. **Freeze correctness.** Before changing anything, capture the current output on a realistic input (or keep the original function beside the new one) so you can compare after. A faster wrong answer is a regression. Done when output equality is a command you can run.
3. **Measure the noise.** Run the real path (production build, realistic data size) at least 5 times on unchanged code. Done when you have a median and a range. To see the cost curve, time 2 or 3 growing sizes (n, 2n, 4n, toward 10 to 100 times the dev sample) and stop growing a version once one run passes about 30 s: a quadratic job at 10 times the data takes 100 times as long, so extrapolate from the curve and label it an estimate. Benchmarking should take minutes of the task, not most of it.
4. **Find where the time goes.** Profile: stage timers, query logs and `EXPLAIN ANALYZE`, a browser trace, a flame graph, a bundle analyzer, a heap snapshot. Done when one cost explains most of the time. When you cannot run anything, count what grows with input (calls in loops, repeated work per row, a scan per lookup), estimate it (3,000 queries × 3 ms ≈ 9 s) and label it an estimate.
5. **Change one thing,** cheapest first: do not do the work, do it once (cache, batch, index), do less of it (select, paginate, bound), do it later or elsewhere, do it faster (algorithm, data structure). Replacing a library or rewriting in another language comes last, and only for a cost the profile points at.
6. **Keep or revert.** Measure the same way. Keep the change when the gain exceeds the noise range and the outputs match. Neutral is a revert. Repeat from step 4 until the goal is met.

Bound check: removing a piece that takes 10% of the run makes the run at most about 11% faster. Confirm the timed work actually happened (awaited, consumed) and count errors, since failures are fast.

## By layer

- Page load, bundle, rendering, images, caching headers: [WEB.md](WEB.md)
- Queries, N+1, indexes, pagination: [DATABASE.md](DATABASE.md)
- Services: round trips, batching, caches, concurrency, streaming: [BACKEND.md](BACKEND.md)
- Memory growth, leaks, allocation: [MEMORY.md](MEMORY.md)
- Writing new code that runs on large inputs or often, even if no one asked for speed: [EFFICIENCY.md](EFFICIENCY.md)

<performance-report>
**Operation:** <what> · **Goal:** <number> · **Method:** <command or tool, runs, data size>
**Baseline:** median <n> (range <a–b>) · **Output check:** <how equality was verified>
| # | Change | Median after | Kept? |
| --- | --- | --- | --- |
| 1 | <change> | <n> | kept / reverted: within noise |
**Result:** <baseline> → <final>, or "not run" with the exact steps to measure.
**Remaining cost:** <where the time goes now>
</performance-report>
