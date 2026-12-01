# Sources

Rewritten in our own words; nothing is copied. Concepts only where the license requires.

- mattpocock/skills, `skills/engineering/diagnosing-bugs/SKILL.md` (MIT): the ladder of feedback loops (failing test, curl, CLI fixture, replay, differential, harness, fuzz, human-in-the-loop), tightening the loop, a reproduction rate for non-deterministic bugs, falsifiable hypotheses with a stated prediction, tagged debug output, regression test only at a seam that holds the real trigger.
- obra/superpowers, `skills/systematic-debugging` (MIT): root-cause tracing backward through the call chain, one change at a time, stop after repeated failed fixes.
- Legacy suite `swe-essential-skills-software-debugging` at commit 35cc01c (this repository, MIT): `references/investigation-patterns.md` for variant search with a calibrated query and its stated boundary, deterministic interleavings for races, heisenbugs, production-only failures, leaks and corruption.
- Trail of Bits `skills` (CC-BY-SA 4.0), concepts only: variant analysis (describe the causal mistake, calibrate the query on the known instance, report the search boundary) and post-patch checking.
- General practice: `git bisect run` exit codes (git documentation), delta debugging (Zeller), the rule of three for confidence from zero failures in n runs.
- Evidence from this repository's own runs: the diagnose baseline never wrote the failing test first (0 of 3); the narrowed-to-the-reported-file miss behind the "same defect elsewhere" step; `evals-shell/diagnose-behavior-*` for the timezone, shared-helper and check-then-act cases.
