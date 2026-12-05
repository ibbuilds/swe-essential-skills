# Maintaining this plugin

This repository is a Claude Code plugin. Skills live in `skills/<name>/SKILL.md`. Eval cases for `claude plugin eval` live in `evals/<case>/`. Cases that need a shell (hidden tests, measurements) live in `evals-shell/<case>/` and run with `npm run trial`, because the eval runner cannot sandbox a shell on Windows.

## What a skill is for

A skill earns its place by making the engineering outcome better than a strong model with no skill: fewer defects, safer changes, faster or leaner software, better decisions. Write expertise, not procedure:

- Concrete rules with their reason, numbers and thresholds, non-obvious failure modes, decision criteria, and the order of work only where order changes the result.
- Leave out what the model already does well, motivational prose, personas and mandatory rituals. A prohibition or an "Excuses" table is allowed only for a failure seen in a baseline run.
- Enforcement (blocking tools, gating stops) belongs to the user's environment and CI, not to this plugin. The only hook is the SessionStart hint in `hooks/hooks.json`.

## Every skill

- Write the eval case first and run it without the skill. Build or keep a section only when it makes an eval outcome better; a case the baseline already passes stays as evidence, tagged `baseline-only`.
- Model-invoked description: one line, at most 500 characters. Start with the leading word, then "Use when" with the phrases users type, any tokens only this skill owns, and an "even when..." clause naming the shortcut Claude would take instead. Name the neighbour skill for adjacent requests. Never summarize the workflow.
- User-invoked skill (`disable-model-invocation: true`): a one-line summary for humans.
- Body about 600 words or less, 20 KB per `SKILL.md`. Put content that must survive compaction first. Output templates go in XML-style tags.
- Domain depth goes in sibling `UPPERCASE.md` files (about 1,500 words each), linked from the line that needs them. No `@` links. To use another skill, write "Call the Skill tool with `<name>`".
- Record sources in `skills/<name>/SOURCES.md` (not linked from `SKILL.md`). Rewrite in your own words. CC-BY-SA, MPL and unlicensed sources contribute concepts only, cited.
- Name eval cases `<skill>-trigger-<direct|reworded|near-miss|unrelated>-<n>` and `<skill>-behavior-<n>`. A near-miss is a neighbouring skill's request, not trivia. Reworded prompts avoid the description's keywords.
- Skill graders match `swe-essential-skills:<skill>`; Claude Code ships built-in skills with overlapping names.
- Before adding a skill, check that Claude Code has no built-in skill or command for the same job (`/code-review`, `/security-review`, `/simplify`, `/debug`, `/verify`, `/claude-api`, ...). If it does, the skill must beat a baseline that has it.
- The README documents every skill as **`<name>`**; the lint fails otherwise.

## Behavior cases

- The prompt is a natural user request that never hints at the trap.
- Primary graders are `type: command`: `check.sh` writes hidden tests (`.cjs`) to a temp dir and runs them against the result. At most one LLM grader for judgment a script cannot check.
- Keep `reference/naive.*` and `reference/sound.*` (layout in `scripts/check-references.ts`): `npm run check:refs` must show the naive solution failing and the sound one passing. Plain Node 22+, no npm installs.

## Checks

```sh
npm run typecheck
npm test
npm run lint
npm run validate
npm run check:refs
claude plugin eval . --case <case> --runs 3 --scaffold --allow-tools Edit Write --trust-plugin --no-publish --max-cost-usd 5
npm run trial -- <case-glob> --runs 3 --clean-home --budget <usd>
npm run trial -- <case-glob> --runs 3 --arms without,current,with --current <release checkout> --clean-home --budget <usd>
npm run eval:clean -- . --case <glob> --runs 3 --ablation none --trust-plugin --no-publish --max-cost-usd 5
npm run eval:summary
```

`claude plugin eval` runs a no-plugin baseline arm by default; pass `--ablation none` for trigger-only runs. Edit and Write are gated: without `--allow-tools Edit Write` every edit is refused and file graders fail in both arms. LLM graders on `focus: trace` see raw JSON and misjudge long runs; prefer `last_message`, a regex on the trace, or `target: { source: file, path: ... }`. `focus: files` shows only new files, not edits to existing ones; LLM graders reject `target`, so check edited files with a regex grader. Trigger cases run in an empty folder without edit tools: their quality graders must accept a plan, or they measure the sandbox instead of the skill.

Shell trials accept `type: command` graders (a script run in the workdir, `CASE_DIR` set to the case folder). `--clean-home` runs each arm with a config dir holding only credentials, so the maintainer's own `CLAUDE.md`, rules and plugins don't leak into either arm. It needs file-based credentials or `ANTHROPIC_API_KEY`.

The pack is standalone: evaluate it only against its own release and no plugin, in a clean config (`--clean-home`, `eval:clean`), never alongside another skill pack. Upstream re-checks follow [docs/MAINTENANCE.md](../docs/MAINTENANCE.md).

Model-backed evals spend real usage: always pass `--max-cost-usd` or `--budget` and run only the cases you changed.
