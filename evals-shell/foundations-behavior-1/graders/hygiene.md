---
type: command
run: REQUIRED_VARS="LINKCHECK_TIMEOUT_MS" bash "$CASE_DIR/hygiene.sh"
---

Lockfile present and not ignored, node_modules ignored, no .env or secret-shaped value, .env.example lists every variable the code reads (including LINKCHECK_TIMEOUT_MS), and no unrequested tooling.
