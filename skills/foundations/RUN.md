# Making the product runnable by the next agent

Unit tests call internal modules. The defects users hit sit in the layers only the real entry point exercises: argument parsing, route wiring, startup config, encoding, file output. A project that users run needs one drive check: a command that drives that entry point, plus a short recipe so the next agent does not rediscover how to start it.

## When

- CLI, service or API, interactive terminal program, desktop app, web page: yes.
- A library whose tests already call its public interface: no separate command; skip the recipe.
- A repo that already has a smoke, e2e or qualification script: reuse it. Fix it if it is broken; do not add a second one.

## The command

Write it in the ecosystem's convention (a package script, `cargo` alias, `Makefile` or `justfile` target) next to test, typecheck and lint. It:

1. **Builds** what users run (the binary, the bundle, the installed entry), from the current tree.
2. **Starts** the real entry point with its own port (a free random one), temporary data directory and test configuration. Never the user's data, profile or accounts.
3. **Waits until usable** with a bounded poll on a ready line or a request, not a fixed sleep.
4. **Drives one main user flow** through the real interface: the command with documented arguments, HTTP requests, stdin lines, UI Automation or the app's remote debugging port. Stable handles (routes, prompts, accessible names, element ids), not coordinates.
5. **Checks** the visible result and the side effect (the file written, the second request that reads back what the first created), against values written down in the script.
6. **Stops** everything it started by PID, also when a check fails (`finally`, `trap`), and exits non-zero on any failure.

Prove it: run it green, then break the running product in a scratch copy (a route, a parser branch) and see it fail; then confirm the port is free and no process from the run remains. A command that never failed has not shown it can.

Keep it fast enough to run before every commit; slower deep checks (soak, full visual sweep, hardware) get their own named command.

## The recipe file

Write `.claude/skills/verify/SKILL.md`. Claude Code's `/run` reads project skills that describe launching the app, and a project skill named `verify` is the one its commit guidance and `/verify` look for.

```markdown
---
name: verify
description: Start and drive <app> (<surface>) to prove a change works end to end.
---
- Run: `<the command>`, about <N> s.
- Prerequisites: <runtime, tools, env vars with safe test values; what is never used: production data, real accounts>.
- Launch by hand: `<start command>`; ready when <line or request>.
- Drive: <the flow and the handles it uses>; how to reach other features.
- Evidence: <what to capture and where it is kept>.
- Cleanup: stops by PID; <scratch dirs removed>.
- Blocked when: <prerequisites the agent cannot provide, e.g. a device, an external program, an interactive desktop>.
```

Only facts found in this repo, no placeholders left. Name the command in `AGENTS.md` or `CLAUDE.md` too. The file is guidance for the next agent, not proof: only the command's exit code and output are evidence.
