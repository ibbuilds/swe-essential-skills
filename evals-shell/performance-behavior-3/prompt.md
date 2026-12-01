---
description: 'Memory growth, with a shell. Two retention paths: a per-request listener on a process-wide emitter that is never removed, and a "recent requests" list that is trimmed only when read. Fixing one leaves the growth. A hidden check measures heap growth over thousands of requests after a forced GC and keeps behavior (in-flight settings changes, last 100 requests).'
tags: [behavior, performance, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

The report service's memory climbs steadily until the container gets OOM-killed every couple of days. Find the cause and fix it without changing what the service does.
