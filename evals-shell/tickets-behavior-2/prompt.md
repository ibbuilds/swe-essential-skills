---
description: 'Candidate tickets. A finished 2FA SPEC.md with nine labelled acceptance items whose ordering matters: secrets must be stored encrypted from the first enrollment, the login check must exist before lockout, recovery codes and org-wide enforcement build on it, and one item needs two human approvals. A hidden script checks one owner per item, no cycles, the ordering constraints and a first ticket that crosses data, server and UI; an LLM grader checks that no ticket is a horizontal layer.'
tags: [behavior, tickets, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Turn SPEC.md into a set of tickets we can work through. We use plain files for now, so put them in TICKETS.md.
