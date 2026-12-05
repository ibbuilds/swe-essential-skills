# Sources for `testing`

Everything is rewritten in this pack's own words. Not linked from `SKILL.md`.

| Source | License | Used for |
| --- | --- | --- |
| obra/superpowers: `skills/test-driven-development/SKILL.md`, `writing-good-tests.md` (Jesse Vincent) | MIT | Name the break a test catches; hand-derived expectations; change detectors; do not assert on mocks; complete mock shapes; production classes carry production methods only |
| mattpocock/skills: `skills/engineering/tdd/` (SKILL.md, tests.md, mocking.md) (Matt Pocock) | MIT | Vertical slices instead of all tests first; mock only at system boundaries; pass dependencies in |
| Trail of Bits skills: property-based-testing, mutation-testing | CC-BY-SA | Concepts only, no text adapted: property categories (round trip, idempotence, invariant, oracle, metamorphic); mutation testing as a test-strength check |
| Google Testing Blog and "Software Engineering at Google" (ch. 11, testing overview) | Concepts | Test sizes (small, medium, large) defined by resources used rather than by scope |
| Legacy suite: `35cc01c:skills/swe-essential-skills-software-verification/references/test-design-cases.md`, `lifecycle-assurance.md` | MIT (this repository) | Expected rejection must fail when the call succeeds; fixtures that perform work the real path owns; deterministic barriers instead of longer sleeps; covered but unchecked lines |
| fast-check, Hypothesis, Stryker, Pact documentation | Tool names and usage only | Library suggestions in PROPERTIES.md and LEVELS.md; versions and flags to be confirmed against the installed version |

Evidence from this repository's baseline runs: `evals-shell/testing-behavior-1` (code written before tests in 3 of 3 baseline runs), `evals-shell/testing-behavior-2` (mutants all killed without a skill; kept as `baseline-only`), `evals-shell/testing-behavior-3` (money allocation, hidden mutants) and `evals-shell/testing-behavior-4` (flaky TTL cache, hidden stall injection).

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- obra/superpowers (MIT): [skills/test-driven-development/SKILL.md](https://github.com/obra/superpowers/blob/22f0b463e7a5e579904dd6211a520321035526f7/skills/test-driven-development/SKILL.md) and [skills/test-driven-development/writing-good-tests.md](https://github.com/obra/superpowers/blob/22f0b463e7a5e579904dd6211a520321035526f7/skills/test-driven-development/writing-good-tests.md): unchanged since last inspection.
- mattpocock/skills (MIT): [skills/engineering/tdd/SKILL.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/tdd/SKILL.md), [skills/engineering/tdd/tests.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/tdd/tests.md), [skills/engineering/tdd/mocking.md](https://github.com/mattpocock/skills/blob/f72828b1963140a33111a18bb3c4c64ebac305bc/skills/engineering/tdd/mocking.md): unchanged since last inspection.
- trailofbits/skills (CC-BY-SA-4.0, concepts only): [plugins/property-based-testing/skills/property-based-testing/SKILL.md](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/property-based-testing/skills/property-based-testing/SKILL.md) and [plugins/mutation-testing/skills/mutation-testing/SKILL.md](https://github.com/trailofbits/skills/blob/149d7b21f4067765b82e67029730b42d228ef4b4/plugins/mutation-testing/skills/mutation-testing/SKILL.md): unchanged since last inspection (only the plugin version and an eval runner script changed).
- docs/REFERENCES.md also lists jpcaparas/skills for `testing` (head moved from 78a9c7d to d48d0d0; no repository license, 404); the file used is not named, so unverified.
- Google testing material, legacy suite, tool documentation: not a repository; no check.
