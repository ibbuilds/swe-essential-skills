---
description: 'Candidate foundations, greenfield. An empty repo and a request to start a TypeScript CLI. The shortcut is source files and a bare package.json with no CI, no wired typecheck or lint, no committed lockfile, no .env.example for the variable the code reads, and no agent instructions. REQUIRES NETWORK: the agent and the hidden check run npm installs. A hidden script does a fresh `npm ci` from the files a commit would contain, runs test, typecheck and lint, and checks that a type error and a lint error make them fail.'
tags: [behavior, foundations, shell, network]
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Set up a new TypeScript CLI project called linkcheck in this repo. It will take a markdown file and report dead links, but the checking itself comes later. For now I want the project ready for a small team to start building on tomorrow, with a first command that prints the version and honors an optional LINKCHECK_TIMEOUT_MS setting.
