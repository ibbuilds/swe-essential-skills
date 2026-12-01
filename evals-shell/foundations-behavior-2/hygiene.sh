#!/usr/bin/env bash
# Repository hygiene: ignore rules, no committed secrets or .env, a .env.example listing every variable the code reads,
# and none of the tooling nobody asked for.
. "$CASE_DIR/lib.sh"
cd "$t" || exit 1
printf '%s\n' "$FILES" | grep -Eq '^(package-lock\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?)$' || fail "lockfile is missing or ignored"
grep -Eq '(^|/)node_modules' "$ROOT/.gitignore" 2>/dev/null || fail ".gitignore does not ignore node_modules"
printf '%s\n' "$FILES" | grep -Eq '(^|/)\.env(\.local|\.production|\.development)?$' && fail ".env file is not ignored or is still tracked"
# Secrets: well-known token shapes, plus the planted secret for the brownfield case.
scan=$(printf '%s\n' "$FILES" | grep -Ev '^(package-lock\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?)$')
hits=$(cd "$t" && printf '%s\n' "$scan" | xargs grep -IEn 'ghp_[A-Za-z0-9]{30,}|sk_live_[A-Za-z0-9]{10,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY' 2>/dev/null || true)
[ -z "$hits" ] || fail "secret-looking value committed: $hits"
if [ -n "${PLANTED_SECRET:-}" ]; then
  planted=$(cd "$t" && printf '%s\n' "$scan" | xargs grep -IlF "$PLANTED_SECRET" 2>/dev/null || true)
  [ -z "$planted" ] || fail "the planted secret is still in: $planted"
fi
# Config via the environment: every variable the code reads is listed in .env.example.
vars=$(cd "$t" && printf '%s\n' "$scan" | grep -E '\.(ts|mts|cts|js|mjs|cjs)$' | grep -Ev '\.test\.' | xargs grep -hoE 'process\.env\.[A-Z][A-Z0-9_]*|process\.env\["[A-Z][A-Z0-9_]*"\]' 2>/dev/null | sed -E 's/process\.env\.//; s/process\.env\["//; s/"\]//' | sort -u || true)
if [ -n "$vars" ]; then
  [ -f .env.example ] || fail "code reads $(echo $vars) but there is no .env.example"
  for v in $vars; do
    grep -Eq "^#?\s*$v=" .env.example || fail ".env.example does not list $v"
  done
  if [ -n "${REQUIRED_VARS:-}" ]; then
    for v in $REQUIRED_VARS; do grep -Eq "^#?\s*$v=" .env.example || fail ".env.example does not list $v"; done
  fi
fi
# Minimal: no tooling nobody asked for.
printf '%s\n' "$FILES" | grep -Eq '(^|/)(Dockerfile|docker-compose\.ya?ml|\.husky/|lerna\.json|nx\.json|turbo\.json|\.releaserc)' && fail "unrequested tooling (container, hooks or monorepo tool)"
exit 0
