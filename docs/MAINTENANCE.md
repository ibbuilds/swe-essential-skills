# Maintenance

How this pack stays current. The owner starts a review; nothing here runs on a schedule or syncs upstream text automatically.

## When to review

- Monthly, when the owner asks.
- On an event: a new Claude model or Claude Code release that changes skills or plugins, a security advisory touching a pattern a skill teaches, a failing eval, or the same friction reported twice.

## Procedure

1. **Baseline.** Record the plugin version and commit, `claude --version` and the models used. Run `npm run typecheck`, `npm test`, `npm run lint`, `npm run validate` and `npm run check:refs`; all must exit 0 before anything changes.
2. **Collect deltas, not a bibliography.** For each upstream in [research-heads.json](research-heads.json), fetch the current head and list commits since the last inspected revision that touch a file some `skills/*/SOURCES.md` cites. Read those diffs and the release notes of Claude Code itself. A file that moved is found again by content, not followed blindly. Downloaded code is read, never run.
3. **Classify each delta** as useful, already covered, rejected or uncertain, with one line of reason. Default to keeping the current text. Check the license before adapting anything: CC-BY-SA, MPL and unlicensed sources contribute concepts only, cited.
4. **Prove a change before making it.** Write or reuse an eval case that fails for the gap, freeze it, and run it on three arms with `npm run trial -- <case> --runs 3 --arms without,current,with --current <released plugin folder> --clean-home`. Keep the change only if the candidate beats the release with no regression on affected cases, or if it repairs a contract or safety defect with no regression. Run held-out cases only on the frozen candidate. A change with no gain is reverted and the case stays as evidence.
5. **Record.** Append an `## Upstream check <date>` section to each affected `SOURCES.md` with permalinks at the inspected revision, the license and the disposition. Add a snapshot to `research-heads.json` without rewriting older ones. Update the README source map, `CHANGELOG.md` and `evals/RESULTS.md` (`npm run eval:summary`) for what changed.
6. **Deliver** on a branch with a pull request and green CI. Releasing, tagging and reinstalling happen only when the owner asks.

## What not to add

No update command, watcher, mirror of upstream skills or per-line attribution. A link checker or diff script is worth writing only once the manual steps become recurring friction.
