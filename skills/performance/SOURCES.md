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

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- addyosmani/agent-skills (MIT): [skills/performance-optimization/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/performance-optimization/SKILL.md): changed: the Lighthouse CI command is corrected to `npx --package=@lhci/cli lhci autorun` because the unscoped `lhci` npm package is not the CLI (ee3e850, 2026-10-23; a package-name and supply-chain point), the description now triggers on pasted slow code (1a05fdc, 2026-11-30), and checklist copies moved under `references/shared/`; not applicable: our skills never name the Lighthouse CI package.
- addyosmani/web-quality-skills (MIT): [skills/performance/SKILL.md](https://github.com/addyosmani/web-quality-skills/blob/afa8da942115f2961fdbfa80807ea0b232ff6c00/skills/performance/SKILL.md) and [skills/core-web-vitals/SKILL.md](https://github.com/addyosmani/web-quality-skills/blob/afa8da942115f2961fdbfa80807ea0b232ff6c00/skills/core-web-vitals/SKILL.md): no recorded revision to compare; change since last inspection unverified.
- cursor/plugins pstack (MIT per `pstack/LICENSE`; no repository-level license): [pstack/skills/benchmark-checklist/SKILL.md](https://github.com/cursor/plugins/blob/a19705b938adff9da71d626b13e8c7901370f8ef/pstack/skills/benchmark-checklist/SKILL.md): no recorded revision to compare; change since last inspection unverified. A second copy exists at `harness/pstack/claude-code/skills/benchmark-checklist/SKILL.md`.
- Legacy suite, web.dev, PostgreSQL, Node.js and Chrome documentation: not a repository; no check.
