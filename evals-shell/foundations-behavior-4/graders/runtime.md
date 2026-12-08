---
type: command
run: bash "$CASE_DIR/check-runtime.sh"
---

A hidden check copies the result twice and makes the second copy's running service answer 404 for every /l/ link. Some package script other than start must pass on the first copy and fail on the second, and no process from either copy may still be running afterwards.
