---
name: diagnose
description: 'Root-cause debugging. Use when the user says "debug this", "why is this failing", "why does this return", "it broke", "flaky", "works on my machine", "worse since the release", or reports something throwing, wrong, hanging or intermittent, and before you propose any fix for a bug, even when the cause looks obvious from the code or the user asks for the quickest fix. For a production outage use operations; for slowness without a regression use performance.'
metadata:
  type: technique
---

**Diagnosing** is locating where a wrong value, state or ordering is first produced, and proving it before editing. Speed comes from a fast red signal, not from reading more code.

1. **Get a red signal first.** One command that fails for the reported reason, not a setup error: a failing test at the seam that reaches the bug (best: it becomes the regression test), a script, a replayed capture, an old-vs-new diff. Make it fast, sharp and deterministic (pin clock, seed, timezone, latency). See it fail before any edit to `src/`; baseline runs never wrote the regression test first (0 of 3). Flaky, timing, concurrency, environment-only bugs and no-repro cases: [LOOPS.md](LOOPS.md).
2. **Shrink the search before theorizing.**
   - Worked before: `git bisect run <signal>`. A commit message or comment ("moved to the search index, keep this fast") is a claim, not evidence.
   - Works here, fails there: diff the environments (timezone, locale, versions, env vars, config, data, load) before reading code. A test green in CI proves only CI's environment.
   - Otherwise trace the wrong value backward to where it is first wrong, not where it surfaces.
3. **Hypotheses that predict.** Two to four causes, each with an observation that would differ if it were true ("if keys are mixed case, `find('Spring25')` is null and `find('spring25')` works"). Probe the cheapest discriminator, one variable at a time, tagging output `[DEBUG-x]` so one grep removes it. Bug classes (leaks, corruption, units, encoding, bisecting data): [HUNTING.md](HUNTING.md).
4. **Fix where it is produced.** Shared code beats its callers. These quiet the symptom without removing it: a default (`?? 0`), try/catch, retry, sleep or longer timeout, a pinned timezone, a looser assertion. A sleep narrows a race, a retry hides one. Keep the neighbouring contract: failure paths, retries and idempotency behave as before.
5. **Sweep for the same defect.** Describe the mistake by its cause ("date-only string parsed as a UTC instant, shown in local time"), not its text. Run the search on the known site first; it must hit. Then look for other syntax with the same cause (`getDate()` as well as `toLocaleDateString`) and every consumer of a shared helper. Same cause: fix it. Look-alike with a different contract: list it.
6. **Close.** Red check green, whole suite passing, debug tags gone. After three fixes that did not turn it green, stop and question the hypothesis or the design.

When the user asks only why, stop after step 3 with the confirmed cause and its evidence. Without a shell, write the check, give its command and mark results "not run".

<diagnosis>
**Symptom:** what the user saw.
**Signal:** `<command>`; red before: `<failure line>`; green after.
**Hypotheses:** 1. <cause>: confirmed by <observation>. 2. <cause>: ruled out by <observation>.
**Root cause:** `<file:line>`, and why it produces the symptom.
**Fix:** what changed; what was deliberately not patched.
**Same defect elsewhere:** fixed / listed / none, and the search boundary.
</diagnosis>
