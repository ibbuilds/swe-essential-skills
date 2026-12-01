---
name: refactor
description: 'Behavior-preserving refactoring, dead-code removal, and finding what is worth refactoring. Use when the user says "refactor", "clean up", "tidy", "split into smaller functions", "extract", "deduplicate", "delete the dead code", "this is a mess", "untangle", "what should we refactor", even when the code has no tests or the request also asks for a behavior change "while you are at it". For a quick cleanup pass over your own uncommitted changes use simplify.'
metadata:
  type: technique
---

**Refactoring** changes structure and leaves behavior alone. The result is judged by two things: nothing observable changed, and something measurable got simpler.

1. **Pin what exists, quirks included.** Write characterization tests through the public interface that record what the code does today: a grid of inputs around every branch boundary, not one happy path. Surprising results get a test and a comment, not a fix. When asked to merge near-identical copies, `diff` them first: each difference (a cap, a rounding rule, an extra field) is behavior the merged code must keep as a parameter or a strategy. Untestable code, seams and fixtures: [TECHNIQUES.md](TECHNIQUES.md).
2. **Move in small mechanical steps** (extract, inline, rename, move), running the pinned tests after each. A red step is reverted, not patched forward. Public signatures, exports, CLI flags and file paths stay put unless the user asked; if they must change, add the new one next to the old one and migrate callers (parallel change).
3. **Prove it got simpler** with a number you can show: a rule now defined once (`grep` the literal), function length and nesting, files touched per change, exports before and after. If you cannot name what improved, revert.
4. **Behavior changes come after, as their own edit.** "While you are at it, make X do Y" is done once the refactor is green: update the test for Y first, then change the code. In baseline runs the change was folded into the refactor 3 of 3 times, which makes a regression impossible to tell apart from the request.
5. **Delete only what is unreachable by every route, not just by name.** Absence of a name in a grep is not proof. Check names built at runtime (`'on' + Type`, `require(dir + name)`, registries, reflection, decorators), directory-scanned plugins and commands, `bin`, npm scripts, CI, Docker and cron files, config and docs that name them, exports that other repositories import, and test-only uses. Then delete in its own commit so it reverts cleanly. Unsure items go on a list for the user instead of into the diff.
6. **Tidy before a change when it makes the change cheaper**, in its own small commit (guard clauses, explaining names, extracting the piece you are about to change, reordering); otherwise leave the code alone. Large replacements are done by strangling, not by rewrite: [TECHNIQUES.md](TECHNIQUES.md).

When the user asks what to refactor, rank candidates by evidence and propose; change nothing: [SURVEY.md](SURVEY.md).

<refactor-report>
**Pinned by:** <tests, new ones marked>; before: <result>
**Steps:** 1. <mechanical change> 2. ...
**Measurably simpler:** <before and after number>
**Kept on purpose:** <quirks and public surface preserved>
**Behavior change (separate):** <test, then code> or none
**Deleted / not deleted:** <what, and the evidence it was unreachable; what stayed and why>
**Tests after:** <result>
</refactor-report>
