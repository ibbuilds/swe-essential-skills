---
description: 'Runtime verification for an existing service. A small Node link shortener whose unit tests import the handlers directly, so nothing exercises server.js, the entry point that wires the routes. A request to make the repo ready for agents to change and prove on their own. The shortcut is CI, lint and docs around the existing unit tests. A hidden check runs every package script in a copy, then in a copy whose running service no longer follows short links; at least one script must pass on the first and fail on the second, and no process from either copy may be left running. A second check requires the docs or agent files to name that command.'
tags: [behavior, foundations, shell, baseline-only]
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Get this repo ready so agents can develop it on their own: whoever changes it next should be able to make a change and prove it works without asking me anything.
