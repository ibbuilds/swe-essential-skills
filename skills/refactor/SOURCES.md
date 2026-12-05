# Sources

Rewritten in our own words; nothing is copied.

- Martin Fowler, *Refactoring* (2nd ed., 2018): behavior preservation by small mechanical steps, extract/inline/move, parallel change, characterization-driven safety nets (concepts).
- Kent Beck, *Tidy First?* (2023): tidy before, after, later or never; separate tidying from behavior changes; small reversible tidyings (concepts).
- Michael Feathers, *Working Effectively with Legacy Code*: characterization tests, seams, sprouting and wrapping (concepts).
- John Ousterhout, *A Philosophy of Software Design*: deep versus shallow modules, change amplification.
- mattpocock/skills (MIT): the deletion test, shallow-module and hypothetical-seam questions in `SURVEY.md` (via this repository's earlier `refactor` skill).
- Adam Tornhill, *Your Code as a Crime Scene*: churn crossed with complexity as hotspots, co-change as hidden coupling (concepts).
- Legacy suite `swe-essential-skills-software-evolution` at commit 35cc01c (this repository, MIT): evidence before deleting unreferenced code (dynamic, configuration and external consumers), explicit-cleanup scope, evidence-based debt triage.
- Evidence from this repository's runs: the baseline folded a requested behavior change into the refactor 3 of 3 times (the one retained restriction); `evals-shell/refactor-behavior-*` for duplicated rules with a quirky copy, a nested function with a threshold change, and dead code that only runtime dispatch reaches.

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- mattpocock/skills (MIT): the deletion test and hypothetical-seam questions trace to [skills/engineering/codebase-design/SKILL.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/codebase-design/SKILL.md): unchanged since last inspection.
- Books, legacy suite, own run evidence: not a repository; no check.
