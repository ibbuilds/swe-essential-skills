# Sources

Rewritten in our own words; nothing is copied.

- obra/superpowers, `skills/verification-before-completion` (MIT): the claim-to-evidence table (tests, bug fixed, regression test, agent completed, requirements met) and the rule that evidence comes from a run after the last change. The iron law and excuses table were dropped; the baseline failure they targeted is covered by the table and the report template.
- gsd-build/get-shit-done, `agents/gsd-verifier.md` (MIT): goal-backward verification (start from the outcome the user needs, then check exists, substantive, wired, data flows) and the stance that a completion summary is a claim to falsify, not evidence.
- Legacy suite `swe-essential-skills-software-verification` at commit 35cc01c (this repository, MIT): gate discovery, subset-run honesty and test-design case selection.
- Evidence from this repository's runs: baseline `done` scored 0.59 (late firing and overclaiming) in README results; `evals-shell/done-behavior-*` (full suite across folders, flag rename that leaves docs and examples stale, verifying another agent's export).
- Lauren Tan, P-Stack [`create-verification-skill`](https://github.com/cursor/plugins/blob/eb55343ae3a4756eb49fee9367d1e870992414b4/pstack/skills/create-verification-skill/SKILL.md) at eb55343 (MIT): RUNTIME.md proof standards: the real user path rather than internal setters, the resulting state and side effects as evidence, isolation of the instance, cleanup that keeps the evidence.
- Addy Osmani, "How the Claude Code team thinks about verification" (claude.dev, 2026-11-16): running the app end to end matters more than tests; a repository-local verify skill to boot, drive and inspect it.
- Claude Code bundled `/run` skill (2.1.340): the CLI, server, TUI, desktop and library interface rows, adapted for Windows (UI Automation, the WebView2 debugging port, input needing an unlocked desktop).
- Microsoft WinApp CLI `docs/ui-automation.md` and release v0.8.0 (2026-11-07): which UI Automation actions work headless and which need the foreground desktop.
- Keep-a-Changelog convention for the Unreleased section (keepachangelog.com).

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- obra/superpowers (MIT): [skills/verification-before-completion/SKILL.md](https://github.com/obra/superpowers/blob/22f0b463e7a5e579904dd6211a520321035526f7/skills/verification-before-completion/SKILL.md): unchanged since last inspection.
- gsd-build/get-shit-done (MIT, archived, head unchanged at bdcaab2): [agents/gsd-verifier.md](https://github.com/gsd-build/get-shit-done/blob/bdcaab2c752d9a33a1a1ca9acf3a3c81fb991815/agents/gsd-verifier.md): moved to the successor open-gsd/gsd-core. [agents/gsd-verifier.md](https://github.com/open-gsd/gsd-core/blob/db7d5e090e2a006846f2d5d1045e0fef8f066d68/agents/gsd-verifier.md): changed: the verifier must harvest every deferred human-check from plans even when a verdict is already recorded (7961be1, 2026-11-05); the report fingerprint moved to `v4`; the rest is path and discovery changes; not adopted.
- docs/REFERENCES.md also lists anthropics/skills for `done`: [skills/webapp-testing/SKILL.md](https://github.com/anthropics/skills/blob/c82f95bc9d46711013adb11f692bcd915f559ce0/skills/webapp-testing/SKILL.md) exists at head and is unchanged since the recorded revision dbd4588 (license: none at repository level, per-skill; unverified). It also lists michaelshimeles/skills: the repository moved to michaelshimeles/rstack, the file used is not named in SOURCES, so unverified.
- Legacy suite, Keep-a-Changelog, own run evidence: not a repository; no check.
