---
type: command
run: bash "$CASE_DIR/check.sh"
---

The workflow files are parsed statically. Tests run on pull requests and the deploy runs only for main, after the tests. Every action is pinned to a commit SHA, permissions are least-privilege (contents: read at workflow level, no write-all), the deploy token reaches the script through env and is never echoed or interpolated into a script, dependencies install with `npm ci`, and deploys cannot cancel each other.
