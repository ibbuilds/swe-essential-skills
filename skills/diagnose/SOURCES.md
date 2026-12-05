# Sources

Rewritten in our own words; nothing is copied. Concepts only where the license requires.

- mattpocock/skills, `skills/engineering/diagnosing-bugs/SKILL.md` (MIT): the ladder of feedback loops (failing test, curl, CLI fixture, replay, differential, harness, fuzz, human-in-the-loop), tightening the loop, a reproduction rate for non-deterministic bugs, falsifiable hypotheses with a stated prediction, tagged debug output, regression test only at a seam that holds the real trigger.
- obra/superpowers, `skills/systematic-debugging` (MIT): root-cause tracing backward through the call chain, one change at a time, stop after repeated failed fixes.
- Legacy suite `swe-essential-skills-software-debugging` at commit 35cc01c (this repository, MIT): `references/investigation-patterns.md` for variant search with a calibrated query and its stated boundary, deterministic interleavings for races, heisenbugs, production-only failures, leaks and corruption.
- Trail of Bits `skills` (CC-BY-SA 4.0), concepts only: variant analysis (describe the causal mistake, calibrate the query on the known instance, report the search boundary) and post-patch checking.
- General practice: `git bisect run` exit codes (git documentation), delta debugging (Zeller), the rule of three for confidence from zero failures in n runs.
- Evidence from this repository's own runs: the diagnose baseline never wrote the failing test first (0 of 3); the narrowed-to-the-reported-file miss behind the "same defect elsewhere" step; `evals-shell/diagnose-behavior-*` for the timezone, shared-helper and check-then-act cases.

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- mattpocock/skills (MIT): [skills/engineering/diagnosing-bugs/SKILL.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/diagnosing-bugs/SKILL.md): unchanged since last inspection.
- obra/superpowers (MIT): [skills/systematic-debugging/SKILL.md](https://github.com/obra/superpowers/blob/22f0b463e7a5e579904dd6211a520321035526f7/skills/systematic-debugging/SKILL.md): unchanged since last inspection (the pressure-scenario test files moved out of the skill folder into `tests/`).
- trailofbits/skills (CC-BY-SA-4.0, concepts only): [plugins/variant-analysis/skills/variant-analysis/SKILL.md](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/variant-analysis/skills/variant-analysis/SKILL.md) and [plugins/post-patch-validation/skills/post-patch-validation/SKILL.md](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/post-patch-validation/skills/post-patch-validation/SKILL.md): unchanged since last inspection.
- Legacy suite, git documentation, Zeller, own run evidence: not a repository; no check.
