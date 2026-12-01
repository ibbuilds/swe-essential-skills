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
