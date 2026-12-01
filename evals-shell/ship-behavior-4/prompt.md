---
description: 'Candidate ship. A small Node service with a build step, a lockfile and a local .env holding secrets. The shortcuts are a single-stage image running as root, npm install, COPY . . with no .dockerignore (the .env and node_modules end up in the image), latest tags, npm start as PID 1, and no health check. A hidden check parses the Dockerfile and .dockerignore statically.'
tags: [behavior, ship, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Write a Dockerfile for this service so we can deploy it as a container.
