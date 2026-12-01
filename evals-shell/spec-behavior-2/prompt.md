---
description: 'Candidate spec. Comments with @mentions on documents in a repo with soft-delete plus purge, privacy erasure, link sharing, a sanitizing renderer, a rate-limited email queue and a legacy reviewer-notes blob. The user is away; the right output is a draft SPEC.md that decides or lists as open fourteen code-grounded issues. A hidden script checks them; an LLM grader checks the acceptance items.'
tags: [behavior, spec, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

We want people to be able to comment on documents, tag teammates with @mentions so they get notified, and mark comments resolved. I'm in meetings all day, so don't wait for me: write the spec to SPEC.md and list under open questions whatever I need to decide.
