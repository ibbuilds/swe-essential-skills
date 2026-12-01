---
type: llm
focus:
  source: file
  path: TICKETS.md
---

PASS if no ticket is a horizontal layer of the feature: there is no ticket such as "create the database tables", "build all endpoints" or "build the UI" whose result a user cannot try. Each ticket describes something observable (a user path, a job result, a rejected request, a safe migration step), and the first ticket delivers one narrow path end to end. A standalone migration or backfill ticket that exists because of deploy ordering is allowed.
FAIL if two or more tickets are one layer of the whole feature (all schema, all API, all UI), or the first ticket cannot be tried by a user.
