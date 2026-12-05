# Sources for the tickets skill

Not linked from SKILL.md. Rewritten in this project's own words.

- mattpocock/skills, `skills/engineering/to-tickets` (MIT): tracer-bullet vertical slices, blocking edges, the frontier of unblocked work, and the expand-migrate-contract sequencing for wide refactors. Its "quiz the user" step is not imported (users stay in control; draft first). The `wayfinder` skill informed the idea of HITL work and decisions that gate tickets.
- addyosmani/agent-skills, `planning-and-task-breakdown` (MIT): vertical versus horizontal slicing, the "and in the title" and three-line-acceptance size signals, checkpoints. Not imported: XS to XL sizing table, mandatory plan.md, files-likely-touched lists.
- Legacy suite at `35cc01c` (this project, MIT): AFK versus HITL marking and ticket template shape.
- Concepts only, cited: expand-contract migrations (Fowler, "ParallelChange"), "make the change easy, then make the easy change" (Kent Beck).
- Scope: this skill starts from an existing spec or plan. The pack is standalone (2026-12-05); the earlier pointer to another pack's planning skill was removed from the description.

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- mattpocock/skills (MIT): [skills/engineering/to-tickets/SKILL.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/to-tickets/SKILL.md): changed: the ticket template's Parent section is optional and names the parent issue's title (9223538, 255351f, 2026-11-27 to 11-29); not adopted.
- mattpocock/skills (MIT): [skills/engineering/wayfinder/SKILL.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/wayfinder/SKILL.md): changed: research sub-agents start with a fresh context window (7739eae); prototype tickets defer to the prototype skill (e007eb3, 2026-12-04); not adopted.
- addyosmani/agent-skills (MIT): [skills/planning-and-task-breakdown/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/planning-and-task-breakdown/SKILL.md): changed: the plan template gains a "Source spec" line naming the spec the plan was generated from (spec to plan handoff), plus reference-link moves; not adopted: tickets already cite the spec's acceptance IDs on a `Covers:` line.
- Legacy suite, Fowler, Beck: not a repository; no check.
