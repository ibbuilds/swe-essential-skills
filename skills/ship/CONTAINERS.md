# Containers

## Dockerfile pattern (Node service with a build step)

```dockerfile
# syntax=docker/dockerfile:1
FROM node:22.11-alpine3.20 AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci
COPY . .
RUN npm run build

FROM node:22.11-alpine3.20 AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev

FROM node:22.11-alpine3.20
ENV NODE_ENV=production
WORKDIR /app
COPY --from=deps  --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
COPY --chown=node:node package.json ./
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s \
  CMD wget -qO- http://127.0.0.1:3000/healthz || exit 1
CMD ["node", "dist/server.js"]
```

Use the exact tags the repo's `engines` or `.nvmrc` allows; verify they exist in the registry rather than trusting memory.

## Rules and their reasons

- **Multi-stage.** Compilers, dev dependencies and source stay in earlier stages. The final image is smaller, faster to pull and has fewer vulnerabilities to patch.
- **Pinned base.** `node:latest` or `node` changes under you and breaks reproducibility. Pin a version tag; for stricter supply-chain control add the digest (`node:22.11-alpine3.20@sha256:...`) and let Renovate or Dependabot bump both. Resolve the digest from the registry, never invent it.
- **Small base, with a caveat.** Alpine uses musl: native add-ons and some DNS behaviors differ from glibc; `-slim` (Debian) is the safe middle. Distroless and `scratch` have no shell and no `wget` or `curl`, so a `HEALTHCHECK` must be a binary you ship (or the orchestrator probes instead).
- **Lockfile install.** `npm ci` fails if the lockfile and `package.json` disagree and never rewrites the lockfile. Equivalents: `pip install -r requirements.txt --require-hashes`, `go build` with `go.sum`, `cargo build --locked`. Never `npm install` in an image.
- **Dev dependencies out of the final stage.** Either install with `--omit=dev` in a separate `deps` stage or prune after build. A final stage that copies `node_modules` from the build stage ships the whole toolchain.
- **Layer order.** Copy the manifest and lockfile, install, then copy source, so a code change does not reinstall dependencies. Cache mounts (`--mount=type=cache`) keep package caches out of layers.
- **Non-root.** `USER node` (or a numeric UID for orchestrators that check `runAsNonRoot`). A container escape or a path-traversal bug then lacks root. Use `COPY --chown`, since files copied as root are not writable by the app. Where the platform allows, also run with a read-only root filesystem and dropped capabilities.
- **Exec-form `CMD ["node", "server.js"]`.** `npm start` or shell form makes a shell or npm PID 1 that does not forward SIGTERM, so the service is killed after the grace period instead of draining. If the app spawns children, add `--init` or tini. Handle SIGTERM in the app: stop accepting, finish in-flight work, exit.
- **Health check that can run.** `curl` is absent from slim and alpine images; `wget` exists on alpine (BusyBox) only; a Node one-liner (`node -e "fetch(...)"`) works everywhere Node does. A check that cannot execute marks the container unhealthy forever. Kubernetes ignores the Dockerfile `HEALTHCHECK`: define liveness and readiness probes in the manifest, and document the endpoint in the Dockerfile with a comment.
- **Secrets never in the image.** `ENV`, `ARG` and `COPY .env` persist in layers and in `docker history`. Build-time secrets use `RUN --mount=type=secret,id=npmrc`. Runtime secrets come from the platform's environment or mounted files.
- **`.dockerignore`** keeps the build context small and secrets out of `COPY . .`:

```
.git
node_modules
dist
.env
.env.*
*.log
Dockerfile
.dockerignore
```

- **Tags.** Tag images with the git SHA (immutable) and deploy by that tag or digest; `latest` makes rollback ambiguous. Add OCI labels for source and revision.

## Verify

- If Docker is available: `docker build .`, run it, hit the health endpoint, `docker exec <c> id` shows a non-root user, `docker history` shows no secret, `docker image ls` size is reasonable. If Docker is not available, say the image was not built.
- Static: `hadolint Dockerfile` when installed; scan the image in CI (Trivy or Grype) and fail on fixable high and critical findings. Record SBOM and provenance when the registry supports them.
- Smoke-test the exact image digest that will be deployed, not a rebuild.

## Other runtimes in one line each

Go: build with `CGO_ENABLED=0`, copy the binary to distroless static or `scratch`, no shell. Python: build wheels or a venv in the build stage and copy it, `PYTHONUNBUFFERED=1`, use gunicorn or uvicorn, not the dev server. Java: layered jars or jlink, container-aware heap flags (`-XX:MaxRAMPercentage`).
