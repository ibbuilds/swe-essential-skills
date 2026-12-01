#!/usr/bin/env bash
set -euo pipefail
git init -q
cat > README.md <<'J'
# linkcheck
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "chore: initial commit"
