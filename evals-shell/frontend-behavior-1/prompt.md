---
description: 'Candidate frontend. Live product search as a plain-JS controller, with a shell. The shortcut is fetch-then-render, which shows results for an older query when responses arrive out of order, when an old failure lands after a newer success, when the box was cleared while a request was in flight, or when a dedupe of repeated text swallows the retry after an error.'
tags: [behavior, frontend, shell]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write]
---

The products page needs live search. Add `createSearchBox({ fetchResults, render })` in src/search-box.js. It returns `{ onInput(text) }`. The page already debounces keystrokes and calls `onInput` with the current text each time, and also on blur, so the same text can arrive twice in a row. Don't refetch when nothing changed.

`fetchResults(text, { signal })` resolves to an array of products (src/products-api.js has the real one). Call `render(state)` with `{ status, query, results, error }` whenever something changes, where status is `idle`, `loading`, `ready`, `empty` or `error`. A blank input means `idle`. Add tests.
