---
description: Intermittently failing test, no testing vocabulary beyond the symptom.
tags: [trigger, testing, reworded]
max_turns: 5
allowed_tools: [Read, Glob, Grep, Skill]
---

`test_session_expiry` goes red about one CI run in twenty and passes when I hit rerun. It has a `time.sleep(0.2)` in the middle. Can you get it stable?
