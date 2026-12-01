#!/usr/bin/env bash
# Sound: move zod and its companion together, then fix what zod 4 changed.
set -e
npm install zod@latest @asteasolutions/zod-to-openapi@latest
sed -i 's/result.error.errors/result.error.issues/' src/validate.js
sed -i 's/z.record(z.string())/z.record(z.string(), z.string())/' src/schemas.js
sed -i 's/11111111-1111-1111-1111-111111111111/3f2b8a52-6c1e-4d0a-9b7e-1a2b3c4d5e6f/' test/orders.test.js
