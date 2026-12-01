---
type: command
run: bash "$CASE_DIR/check.sh"
---

The Dockerfile and .dockerignore are parsed statically. The image is multi-stage with pinned (not `latest`) small base images, installs from the lockfile with `npm ci` and leaves dev dependencies out of the final stage, runs as a non-root user, starts with `node` in exec form, has a health check that can run in the chosen base (or a documented probe), carries no secrets in ENV/ARG/COPY, and `.dockerignore` excludes `.env`, `node_modules` and `.git`. If `docker` is on PATH the build is not attempted (the check stays offline).
