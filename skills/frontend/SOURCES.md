# Sources

Everything is rewritten in our own words. Nothing is copied.

| Source | License | Used for |
| --- | --- | --- |
| vercel-labs/agent-skills `skills/react-best-practices` (rules `async-*`, `bundle-barrel-imports`, `server-serialization`, `server-auth-actions`, `rerender-*`, `rendering-hydration-*`) | MIT (declared in the skill's frontmatter; the repo root has no license file) | Priority order and the concepts in REACT.md |
| vercel-labs/agent-skills `skills/web-design-guidelines` (pointer to vercel-labs/web-interface-guidelines) | Not verified; concepts only | Form and focus checklist ideas |
| addyosmani/web-quality-skills `core-web-vitals`, `accessibility`, `performance` | MIT | Metric thresholds, measure-first order, LCP/INP/CLS fix list (now in performance/WEB.md) and ACCESSIBILITY.md |
| Legacy suite `swe-essential-skills-client-engineering` (`platform-and-state-patterns.md`, git `35cc01c`) | This repository (Apache or MIT per its LICENSE) | Stale search results, optimistic rollback, ambiguous writes, error routing, IME composition in ASYNC-STATE.md |
| `skills/done/UI.md` in this repository (now the web section of `done/RUNTIME.md`) | This repository | Browser verification steps and evidence template in BROWSER.md |
| W3C WCAG 2.2 (success criteria 1.3.5, 1.4.1, 1.4.4, 1.4.10-13, 2.2.1-2, 2.4.7, 2.4.11, 2.5.3, 2.5.7-8, 3.3.7-8) | W3C document license; concepts only | Accessibility requirements |
| W3C WAI-ARIA Authoring Practices Guide | W3C document license; concepts only | Widget keyboard patterns, dialog behavior |
| web.dev and Chrome documentation (Core Web Vitals thresholds, LCP breakdown, INP, Chrome DevTools MCP tool list) | Concepts and numbers only | performance/WEB.md, BROWSER.md |
| React documentation (error boundaries, effects, `startTransition`, StrictMode) | Concepts only | ASYNC-STATE.md, REACT.md |
| AWS Builders' Library, "Making retries safe with idempotent APIs" | Concept only | Idempotency key per intent |

Unverified numbers: the roughly 200 KB first-route JavaScript budget is a common heuristic, and automation catching "a third to a half" of accessibility issues is an approximation from vendor studies. Both are labelled as such in the skill.

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- vercel-labs/agent-skills: [skills/react-best-practices/SKILL.md](https://github.com/vercel-labs/agent-skills/blob/5a37a6329fbad3666c3207392a6a7c0110e92efb/skills/react-best-practices/SKILL.md) and its `rules/` files (76 files): unchanged since last inspection. License: the repository has no license file; MIT is declared in the skill frontmatter.
- vercel-labs/agent-skills: [skills/web-design-guidelines/SKILL.md](https://github.com/vercel-labs/agent-skills/blob/5a37a6329fbad3666c3207392a6a7c0110e92efb/skills/web-design-guidelines/SKILL.md): changed: the guidelines are now bundled at a pinned revision (`references/command.md`) instead of fetched from `main` at run time (f766b64, 2026-11-09); license still not verified (no repository license, none in frontmatter); not adopted.
- addyosmani/web-quality-skills (MIT): [skills/core-web-vitals/SKILL.md](https://github.com/addyosmani/web-quality-skills/blob/afa8da942115f2961fdbfa80807ea0b232ff6c00/skills/core-web-vitals/SKILL.md), [skills/accessibility/SKILL.md](https://github.com/addyosmani/web-quality-skills/blob/afa8da942115f2961fdbfa80807ea0b232ff6c00/skills/accessibility/SKILL.md), [skills/performance/SKILL.md](https://github.com/addyosmani/web-quality-skills/blob/afa8da942115f2961fdbfa80807ea0b232ff6c00/skills/performance/SKILL.md): no recorded revision to compare; change since last inspection unverified.
- Legacy suite, this repository's `done/UI.md`, W3C, web.dev, React and AWS documentation: not a repository; no check.
