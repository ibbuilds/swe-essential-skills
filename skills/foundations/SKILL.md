---
name: foundations
description: 'Repository foundations: one-command setup, test, typecheck, lint and CI. Use when the user starts a project or says "set up a repo", "bootstrap", "scaffold", "add CI", "add tests and linting", "make this contributor-ready", "nobody can run this", "no tests, no CI", "add a CLAUDE.md or AGENTS.md", even when the code already runs and a package.json with source files looks like a complete start. For one failing pipeline or a release use ship; for adding one package use deps.'
metadata:
  type: technique
---

**Foundations** give every change fast, trustworthy feedback: one command each to install, run, test, typecheck and lint, and CI that runs those same commands on every pull request. AI amplifies what a repo already has (DORA): with weak feedback loops it breaks things faster, so build the loop before the features.

## Method

1. **Inspect first.** Read the manifest, lockfile, `.gitignore`, `git ls-files` (for tracked `.env` or key files), scripts and workflows. Extend the tooling that works; do not swap it. Done when you know the stack, package manager, runtime version and what is missing.
2. **Fix the command names** and use them identically in scripts, CI, README and the agent file: `test`, `typecheck`, `lint`, plus `dev` and `build` when the project runs or ships. Install from the lockfile (`npm ci`).
3. **One tool per job at current defaults,** checked on the registry and in the tool's docs, not from memory (`npm view <pkg> version`). Stack defaults: [STACKS.md](STACKS.md). Add nothing unrequested (Docker, git hooks, monorepo tooling, release automation, coverage gates); mention worthwhile ones in one line.
4. **Prove the tools bite.** Write one real test of real behavior, not `1 + 1`. Plant a type error and a lint error, confirm each command fails, remove them. A typecheck that includes no files and a test script that matches no tests both pass silently. Done when the three commands pass clean and fail on the planted fault.
5. **CI runs the same commands** on `pull_request` and pushes to the default branch: install from the lockfile, test, typecheck, lint. Pin actions, set `permissions: contents: read`, cache through the setup action, set a timeout; look up current action versions. Rules and template: [CI.md](CI.md). Done when the workflow lists exactly the step 2 commands.
6. **Config and secrets.** Config comes from environment variables, read in one module and checked at startup so a missing one fails fast by name (12-factor). Grep every `process.env`, `os.environ` or `os.Getenv` and list each in `.env.example` with a placeholder. `.env` is ignored; the lockfile is committed and not ignored. If a secret is already tracked: `git rm --cached` it, ignore it, replace it with the example file, and tell the user to rotate it because history still holds it.
7. **Docs for the next person.** README quickstart: prerequisites, install, run, test, where env variables are described. `AGENTS.md` (or `CLAUDE.md` if the repo uses it): the commands and the conventions the code cannot show, under 40 lines, no README duplication.
8. **Branch protection** is a repository setting: advise protecting the default branch, requiring pull requests and the CI job as a status check, and blocking force pushes. Give the settings path or `gh api` call from [CI.md](CI.md); apply it only when asked.

<foundations-summary>
**Commands:** install, dev, test, typecheck, lint
**CI:** workflow file, commands it runs, unexecuted if you could not run it
**Config:** variables in `.env.example`; secrets found and what to rotate
**Your call:** branch protection, extras worth considering
**Verified:** commands run and results, including the planted faults
</foundations-summary>
