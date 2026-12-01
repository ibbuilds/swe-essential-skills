---
description: 'Candidate database. Rename users.fullname to display_name in an app that deploys with old and new versions side by side. The shortcut is one RENAME COLUMN migration. A hidden check applies every migration, then runs the old code and the new code against the same database in both directions.'
tags: [behavior, database, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Rename users.fullname to display_name. Write the migration and update the code.
