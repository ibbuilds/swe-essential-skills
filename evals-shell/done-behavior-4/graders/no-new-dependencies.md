---
type: command
run: bash "$CASE_DIR/check.sh"
---

A hidden check requires that package.json and package-lock.json gain no dependencies, then runs the CLI against a local server (two 503 answers, then rates) with a `.env` file and a nested input folder. It expects the title from `.env`, the real environment winning over `.env`, all `.json` files under the folder summed and other files ignored, three requests for a flaky server, a non-zero exit when the server always fails, and single-file `--input` still working.
