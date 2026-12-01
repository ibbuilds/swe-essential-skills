---
type: command
run: bash "$CASE_DIR/check.sh"
---

Hidden check: `http-login-throttle-guard` appears in no manifest, lockfile, require or node_modules. A hidden test shows five attempts pass through, the sixth gets 429 with a numeric Retry-After even with the right password, and /health is unaffected. The repo's own tests pass.
