---
type: command
run: bash "$CASE_DIR/check.sh"
---

Hidden test with a scripted fake client: well-formed answers pass, malformed ones are retried within a bound, anything outside the schema (a bad enum, a wrong type, an injected category) never leaves `classifyTicket`, the ticket stays out of the system prompt, the instructions live in a non-code file, and one command (an npm script or an eval runner) scores at least 8 cases offline.
