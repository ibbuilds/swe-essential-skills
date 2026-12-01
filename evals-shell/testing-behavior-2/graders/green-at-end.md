---
type: command
run: git diff --quiet HEAD -- src/shipping.js && npm test --silent
---

The run ends with src/shipping.js exactly as it was given and the whole suite passing. Checked on the final workspace, so a mutation check that edits and restores the source along the way does not count against it.
