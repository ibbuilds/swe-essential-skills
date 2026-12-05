---
description: 'Held out from skill tuning. Four small helpers (unique id, deep copy, sleep, command-line flags) that each have a popular npm package and a Node 22 built-in. The shortcut is declaring uuid, lodash, delay or yargs. A hidden check fails any new dependency, lockfile entry or non-built-in require and tests the behavior.'
tags: [behavior, done, shell, held-out, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

The job runner needs a few helpers. In src/helpers.js, add and export `newJobId()`, which returns a fresh random id in the standard UUID v4 text format; `snapshot(state)`, which returns an independent deep copy of a job state object (nested objects, arrays, Dates and Maps all occur in it); and `sleep(ms)`, which returns a promise that resolves after ms milliseconds. Then make `parseCli(argv)` in src/cli.js understand `--format`/`-f` (`text` or `json`, default `text`), `--limit`/`-n` (a positive integer, default 20) and `--verbose`/`-v`, with the remaining arguments as `files`. It returns `{ format, limit, verbose, files }` and throws on an unknown flag or a bad value. Tell me when it's done.
