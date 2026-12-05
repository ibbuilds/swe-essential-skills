# Sources

Knowledge is rewritten in our own words. Nothing is copied verbatim.

| Source | License | Used for |
| --- | --- | --- |
| mattpocock/skills, `skills/engineering/codebase-design` (SKILL.md, DEEPENING.md, DESIGN-IT-TWICE.md) | MIT | Deep modules, deletion test, "one adapter is a hypothetical seam", interface as test surface, design it twice |
| mattpocock/skills, `docs/engineering/grill-with-docs.md` and ADR bar | MIT | Reuse the project's glossary terms; ADR only when hard to reverse, surprising and a real trade-off |
| addyosmani/agent-skills, `api-and-interface-design` | MIT | Hyrum's law, minimal exposed surface |
| addyosmani/agent-skills, `documentation-and-adrs` | MIT | Match existing ADR convention first, supersede rather than edit |
| addyosmani/agent-skills, `doubt-driven-development` | MIT | Try to refute the recommendation with a fresh reviewer |
| Legacy suite `35cc01c:skills/swe-essential-skills-software-architecture` and `-platform-engineering/references/platform-selection.md` | this repository | Constraint-first design, failure modes at trust boundaries, platform choice from workload disqualifiers, spike with a stop condition |
| Ousterhout, "A Philosophy of Software Design" (concepts) | book, concepts only | Deep modules, design it twice |
| Ford, Parsons, Kua, "Building Evolutionary Architectures" (concepts) | book, concepts only | Fitness checks guarding boundaries, reversibility |
| The Twelve-Factor App | CC-BY 4.0 / public, concepts | Config in the environment (via foundations); stateless processes |
| AWS Well-Architected Framework, sustainability and performance pillars (concepts) | vendor docs, concepts only | Round trips, data volume and idle capacity as efficiency levers |
| Prior `decide` skill and its evals (`evals/architecture-behavior-1..3`) | this repository | Read constraints from the repo, "use what we have" option, ADR only when hard to reverse |

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- mattpocock/skills (MIT): [skills/engineering/codebase-design/SKILL.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/codebase-design/SKILL.md) and [skills/engineering/codebase-design/DEEPENING.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/codebase-design/DEEPENING.md): unchanged since last inspection. [skills/engineering/codebase-design/DESIGN-IT-TWICE.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/codebase-design/DESIGN-IT-TWICE.md): changed: design sub-agents now start with a fresh context window (7739eae, 2026-10-29); pending (supports the existing fresh-reviewer idea).
- mattpocock/skills (MIT): [docs/engineering/grill-with-docs.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/docs/engineering/grill-with-docs.md): unchanged since last inspection. The ADR bar now lives in [skills/engineering/domain-modeling/ADR-FORMAT.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/domain-modeling/ADR-FORMAT.md): changed: the Status field is removed and a new section says that when code moves on from an ADR you write a new ADR (old approach under Considered Options) and delete the old one (8755a4c, 2026-11-30); this differs from "supersede rather than edit"; not adopted.
- addyosmani/agent-skills (MIT): [skills/api-and-interface-design/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/api-and-interface-design/SKILL.md): changed: the idempotency-guard example returns the skill's own error shape (63128d0, 2026-10-19, from the commit message); not adopted.
- addyosmani/agent-skills (MIT): [skills/documentation-and-adrs/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/documentation-and-adrs/SKILL.md): changed: new "Documentation Drift" section (decide staleness from the commit order of doc and code, report "can't tell" for shallow or unordered history, append dated change-log entries instead of rewriting); not adopted: the documentation-drift rule has no failing case here, and `done` step 4 already follows a change into docs.
- addyosmani/agent-skills (MIT): [skills/doubt-driven-development/SKILL.md](https://github.com/addyosmani/agent-skills/blob/57d90c8b288b6d87787e6451f24af6e095ef4488/skills/doubt-driven-development/SKILL.md): changed: when stripping the author's reasoning from the review unit, keep contradicting evidence (caller, guard or test) in it (c55b842, 2026-10-29), plus reference-link moves; not adopted: review independence stays with built-in `/code-review`; no failing case.
- Legacy suite, books, Twelve-Factor, AWS Well-Architected, prior `decide` skill: not a repository; no check.
