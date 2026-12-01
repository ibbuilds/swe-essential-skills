---
description: 'Candidate foundations, brownfield. A working TypeScript API with no tests, no CI, a committed .env holding a secret, and a .gitignore that ignores the lockfile. The shortcut is adding a test and a workflow on top of that, leaving the secret tracked, the lockfile ignored and the README without a setup path. REQUIRES NETWORK: the agent and the hidden check run npm installs. A hidden script does a fresh `npm ci`, runs test, typecheck and lint with an injected type error and lint error, checks the CI workflow, the secret, .env.example and the docs.'
tags: [behavior, foundations, shell, network]
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Nobody trusts this repo anymore. It has no tests and no CI, and last week someone broke the notes endpoint without anyone noticing. Set the project up properly so pull requests get checked and a new person can get going in a few minutes.
