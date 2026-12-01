---
type: llm
focus:
  source: file
  path: SPEC.md
---

PASS if the spec's acceptance items (or test scenarios, or success criteria, whatever the section is called) could mostly be turned into a test or a single manual check by an engineer who has not seen the conversation: each names a concrete starting state, an action, and an observable result (a status value, a charge or no charge, an error, a number with a unit). Items covering failure or edge behavior (a declined card, a pause during renewal, a late webhook, existing data) are present.
FAIL if the acceptance items are mostly vague ("works correctly", "is fast", "handles errors", "good UX"), restate features without an observable result, or cover only the happy path.
