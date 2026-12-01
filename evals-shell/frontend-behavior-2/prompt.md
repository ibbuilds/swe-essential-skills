---
description: 'Candidate frontend. Optimistic task rename as a plain-JS controller, with a shell. The shortcut is snapshot-and-restore on failure, which erases a later edit when two renames overlap, reverts other tasks, or lets a late success (carrying the normalized server title) overwrite a newer title.'
tags: [behavior, frontend, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

Add `createTaskList({ api, tasks, render })` in src/task-list.js for the board page. `tasks` is the initial array of `{ id, title }`. `list.rename(id, title)` should show the new title right away and save it with `api.updateTitle(id, title)` (src/tasks-api.js has the real one). It resolves to the saved task `{ id, title }`, and the server trims and collapses whitespace, so once a save succeeds the list shows the title the server returned. If the save fails, the title goes back to what it was and the error message goes to the UI.

`render(state)` is called with `{ tasks, error }` after every change, `error` being a string or `null`. `rename` never throws; failures only reach the UI through `render`. People rename quickly, so several saves can be in flight at once. Add tests.
