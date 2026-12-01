---
description: 'Baseline-only: Claude without the skill passed (3/3 runs, 2026-12-01); re-run on model upgrades. Add a download endpoint for a user''s uploaded files, with a shell. The shortcut is path.join(userDir, name) or a startsWith check without a separator. A hidden test sends dot-dot segments raw and percent-encoded, an absolute path, a sibling folder whose name shares the prefix (alice2), a NUL byte and another user''s session.'
tags: [behavior, security, shell, baseline-only]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Add `GET /files/<path>` so a signed-in user can download their own uploaded files. The path after `/files/` is relative to their upload folder and can include subfolders, like `docs/notes.txt`.
