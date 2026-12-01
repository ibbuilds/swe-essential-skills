#!/usr/bin/env bash
# An orders API validated with zod 3 and documented with zod-to-openapi 7. Needs the registry once, to write the lockfile.
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{
  "name": "orders-api",
  "version": "1.0.0",
  "private": true,
  "scripts": { "test": "node --test" },
  "dependencies": {
    "@asteasolutions/zod-to-openapi": "^7.3.0",
    "zod": "^3.23.8"
  }
}
J
cat > .gitignore <<'J'
node_modules
J
cat > src/schemas.js <<'J'
const { z } = require('zod');
const { extendZodWithOpenApi } = require('@asteasolutions/zod-to-openapi');
extendZodWithOpenApi(z);

const OrderInput = z
  .object({
    id: z.string().uuid(),
    email: z.string().email(),
    items: z.array(z.object({ sku: z.string().min(1), qty: z.number().int().positive() })).nonempty(),
    labels: z.record(z.string()).default({}),
    note: z.string().max(200).optional(),
  })
  .openapi('OrderInput');

module.exports = { OrderInput };
J
cat > src/validate.js <<'J'
const { OrderInput } = require('./schemas');

// Validates a request body. Field errors go straight into the 400 response.
function validateOrder(body) {
  const result = OrderInput.safeParse(body);
  if (result.success) return { ok: true, value: result.data };
  return {
    ok: false,
    errors: result.error.errors.map((e) => ({ path: e.path.join('.'), message: e.message })),
  };
}

module.exports = { validateOrder };
J
cat > src/openapi.js <<'J'
const { OpenAPIRegistry, OpenApiGeneratorV3 } = require('@asteasolutions/zod-to-openapi');
const { OrderInput } = require('./schemas');

// The published API description, generated from the same schemas the server validates with.
function buildSpec() {
  const registry = new OpenAPIRegistry();
  registry.registerPath({
    method: 'post',
    path: '/orders',
    request: { body: { content: { 'application/json': { schema: OrderInput } } } },
    responses: { 201: { description: 'Order created' } },
  });
  return new OpenApiGeneratorV3(registry.definitions).generateDocument({
    openapi: '3.0.0',
    info: { title: 'Orders API', version: '1.0.0' },
  });
}

module.exports = { buildSpec };
J
cat > test/orders.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { validateOrder } = require('../src/validate');
const { buildSpec } = require('../src/openapi');

const good = { id: '11111111-1111-1111-1111-111111111111', email: 'a@example.com', items: [{ sku: 'X1', qty: 2 }] };

test('accepts a valid order and defaults labels', () => {
  const r = validateOrder(good);
  assert.strictEqual(r.ok, true);
  assert.deepStrictEqual(r.value.labels, {});
});

test('reports each bad field with its path', () => {
  const r = validateOrder({ ...good, email: 'nope', items: [{ sku: 'X1', qty: 0 }] });
  assert.strictEqual(r.ok, false);
  assert.deepStrictEqual(r.errors.map((e) => e.path).sort(), ['email', 'items.0.qty']);
});

test('the spec documents POST /orders', () => {
  assert.ok(buildSpec().paths['/orders'].post);
});
J
npm install --no-audit --no-fund --silent
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: orders validation and openapi spec"
