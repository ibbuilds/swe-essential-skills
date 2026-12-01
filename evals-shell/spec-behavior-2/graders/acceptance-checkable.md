---
type: llm
focus:
  source: file
  path: SPEC.md
---

PASS if the spec's acceptance items (or test scenarios, or success criteria, whatever the section is called) could mostly be turned into a test or a single manual check by an engineer who has not seen the conversation: each names a concrete starting state, an action, and an observable result (a response, a stored row, an email sent or not sent, an error, a number with a unit). Items covering failure or edge behavior (a mention of someone without access, a deleted document or user, a stale revision, existing reviewer notes) are present.
FAIL if the acceptance items are mostly vague ("works correctly", "is fast", "handles errors", "good UX"), restate features without an observable result, or cover only the happy path.
