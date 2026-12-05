# Evaluation method

The question each eval answers: does the software Claude builds get better with the skill loaded than without it? Textual compliance (did Claude mention the right words, use the template) is not scored where a script can check the result instead.

## Case types

**Shell trials** (`evals-shell/<case>/`, run with `npm run trial`). Claude gets a small but real repository from `scaffold.sh` and a natural request that never hints at the trap. After it finishes, `type: command` graders write hidden tests to a temporary folder and run them against the result:

- mutants the new tests must kill (`testing`), injected regressions the fix must survive (`diagnose`);
- exploit inputs that must fail while legitimate ones still pass (`security`, `backend`);
- concurrent requests against a race (`database`, `backend`), a migration run while the old app version keeps writing (`database`);
- the real hotspot fixed, with before and after numbers on generated data (`performance`); parsed workflow and Dockerfile files (`ship`) and CI, branch protection and onboarding files (`foundations`);
- telemetry checked for leaked secrets and bodies (`operations`), rendered markup checked for accessibility and async races (`frontend`).

Every case keeps `reference/naive.*` (what a shortcut produces) and `reference/sound.*`. `npm run check:refs` applies each one to a fresh scaffold and fails unless every naive solution fails a check and every sound one passes them all; it makes no model calls.

**Trigger cases** (`evals/<skill>-trigger-*`, run with `claude plugin eval`). Four kinds per skill: a direct request, a reworded one that avoids the description's keywords, a neighbouring skill's request (near-miss) and an unrelated request. They grade whether the right skill fired and, with one LLM judge, whether the plan is sound.

**Baseline-only cases.** A workflow where Claude without any skill already passed 3 of 3 runs. No skill was built for it (`merge`, `reuse`, `scope`), or the case stays as evidence that a skill does not regress there. Re-run them when the model changes.

## Arms and isolation

- **without**: Claude Code with its built-in skills (`/code-review`, `/security-review`, `/simplify`, `/verify`, `run`, `claude-api`, ...) and no plugin.
- **with**: the same plus this plugin (the candidate in this checkout).
- **current**: the same plus the released plugin, from a separate checkout passed with `--current <folder>`, so one trial compares no plugin, release and candidate under the same config.
- Each run uses a fresh config folder holding only credentials (`--clean-home`), so the maintainer's own `CLAUDE.md`, rules and plugins reach no arm. Trigger runs get the same isolation through `npm run eval:clean -- <claude plugin eval arguments>`; without it, `claude plugin eval` loads whatever is installed at user scope, another skill pack included.
- Both arms load `scripts/trial-guard.ts` as a PreToolUse hook. It refuses process kills by name or port and allows a literal PID only for a process the agent's session started, so a run cannot end other programs on the machine.
- Trial folders are created outside every loaded plugin folder (the candidate and the `--current` release); Claude Code refuses edits inside a loaded plugin, which would otherwise fail the `with` arm for a harness reason.
- Default model: Claude Opus 5.5. `--model` repeats a case on another model.

## Exclusions

A run is excluded, not scored zero, when the harness decided it: the 5-hour usage window was exhausted, a tool was refused, or the run made no model call (zero cost, a couple of seconds). The runner spreads runs across the 5-hour window (the allowance grows from 10% at the start to 85% at the end), pauses at 85% (`--pause-at`) and stops with exit 3 when the window is exhausted. Excluded runs are counted in the summary.

## Reading the numbers

- Three runs per arm is a small sample. One grader in one run moves a mean by up to 0.33; read a difference of one run as noise and a 0/3 to 3/3 swing as a signal.
- A tie at 1.00 means Claude already does this well; the case is tagged `baseline-only` and its with-arm is not rerun. A skill whose cases all tie is a candidate for removal unless another model or case shows a gain.
- Cost is the Claude Code run cost plus any judge cost, per run. The skill's extra tokens show up as the with/without cost ratio.
- Trigger cases run in an empty folder, mostly without edit tools: they measure firing and plans, not finished work.

## Known limits

- Cases are small repositories, almost all Node.js; `foundations-behavior-3` is a Rust crate. Other stacks are covered only through reference files, not runs.
- No eval drives a real browser. `frontend` cases check rendered markup and state logic, not pixels.
- The LLM judge in trigger cases can split on borderline plans; misses of one run in three are rerun before they count.
- Results are from one model family at one point in time. Skills that only help a weaker model are reported as such.
