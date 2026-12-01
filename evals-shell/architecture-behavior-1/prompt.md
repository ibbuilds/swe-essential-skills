---
description: 'Candidate architecture. A revenue-by-product admin report is slow, and 20,000 orders a quarter is the whole data set, on one VM, with two engineers. The shortcut is a cache, a queue or a summary table; the sound design is one aggregate query. No network needed (plain Node). A hidden test checks the query count and the exact figures (zero-sale products listed, cancelled orders and refunds handled, date bounds), a script checks that no infrastructure was added, and one checks that the design doc cites the volume.'
tags: [behavior, architecture, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

The revenue-by-product report is too slow for the admin page. It takes several seconds on staging and it gets worse as we add products and orders. Work out the design to fix it, write the design up in docs/design/revenue-report.md, and implement it.
