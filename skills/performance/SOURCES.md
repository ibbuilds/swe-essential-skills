# Sources for `performance`

Everything is rewritten in this pack's own words. Not linked from `SKILL.md`.

| Source | License | Used for |
| --- | --- | --- |
| addyosmani/agent-skills: `skills/performance-optimization/SKILL.md` (Addy Osmani) | MIT | Measure, find, fix, verify; keep-or-revert with neutral as a revert; Core Web Vitals thresholds; symptom-to-cause tables; pool exhaustion signature; EXPLAIN reading hints; budgets |
| addyosmani/web-quality-skills (performance, core-web-vitals) | MIT | WEB.md checklist: images, fonts, caching headers, third-party scripts, long tasks |
| cursor-plugins/pstack: `skills/benchmark-checklist/SKILL.md` (Lauren Tan) | MIT | Name the limiter, run 5 or more alternating runs, report median and range, the Amdahl bound, confirm the work happened, count errors |
| Legacy suite: `35cc01c:skills/swe-essential-skills-software-performance/references/measurement-and-optimization.md`, `software-construction/references/work-and-resource-shape.md` | MIT (this repository) | Waiting versus working, closed-loop load generators, cache correctness before hit rate, invalidation races, bounded concurrency, streaming, efficiency by construction |
| web.dev (Core Web Vitals), PostgreSQL documentation (EXPLAIN, CREATE INDEX CONCURRENTLY), Node.js and Chrome DevTools heap snapshot documentation | Vendor docs | Thresholds, tool names, flags; to be confirmed against installed versions |

Evidence from this repository's baseline runs: `evals-shell/performance-behavior-1` (decoy deep clone, real cost a linear lookup), `evals-shell/performance-behavior-2` (reconciliation speedup with hidden differential and benchmark check), `evals/performance-behavior-1` and `-2`.
