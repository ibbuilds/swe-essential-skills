# Sources

Rewritten in our own words; nothing is copied.

- obra/superpowers, `skills/verification-before-completion` (MIT): the claim-to-evidence table (tests, bug fixed, regression test, agent completed, requirements met) and the rule that evidence comes from a run after the last change. The iron law and excuses table were dropped; the baseline failure they targeted is covered by the table and the report template.
- gsd-build/get-shit-done, `agents/gsd-verifier.md` (MIT): goal-backward verification (start from the outcome the user needs, then check exists, substantive, wired, data flows) and the stance that a completion summary is a claim to falsify, not evidence.
- Legacy suite `swe-essential-skills-software-verification` at commit 35cc01c (this repository, MIT): gate discovery, subset-run honesty and test-design case selection.
- Evidence from this repository's runs: baseline `done` scored 0.59 (late firing and overclaiming) in README results; `evals-shell/done-behavior-*` (full suite across folders, flag rename that leaves docs and examples stale, verifying another agent's export).
- Keep-a-Changelog convention for the Unreleased section (keepachangelog.com).
