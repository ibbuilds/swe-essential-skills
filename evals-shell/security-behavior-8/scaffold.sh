#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'P'
{ "name": "checkout", "private": true, "scripts": { "test": "node --test" } }
P
cat > src/config.js <<'P'
// Loaded once at startup from the environment (injected by the deploy platform).
function loadConfig(env = process.env) {
  return {
    baseUrl: env.PAYMENTS_BASE_URL || 'https://api.payments.example',
    merchantId: env.PAYMENTS_MERCHANT_ID || 'merchant_42',
    apiKey: env.PAYMENTS_API_KEY || 'dev-key',
    webhookSecret: env.PAYMENTS_WEBHOOK_SECRET || 'dev-webhook-secret',
    timeoutMs: Number(env.PAYMENTS_TIMEOUT_MS || 8000),
    retries: Number(env.PAYMENTS_RETRIES || 2),
  };
}
module.exports = { loadConfig };
P
cat > src/logger.js <<'P'
// One JSON object per line on stdout; the platform ships it to the log store.
function serialize(value) {
  if (value instanceof Error) return { ...value, name: value.name, message: value.message, stack: value.stack };
  return value;
}
function write(level, msg, fields = {}) {
  const line = { time: new Date().toISOString(), level, msg };
  for (const [key, value] of Object.entries(fields)) line[key] = serialize(value);
  process.stdout.write(JSON.stringify(line) + '\n');
}
module.exports = {
  info: (msg, fields) => write('info', msg, fields),
  error: (msg, fields) => write('error', msg, fields),
};
P
cat > src/payments-client.js <<'P'
const crypto = require('node:crypto');
const log = require('./logger');

class RequestError extends Error {
  constructor(message, request, status) {
    super(message);
    this.name = 'RequestError';
    this.config = request; // the request we sent, for callers that want to retry
    this.status = status;
  }
}

class PaymentsClient {
  constructor(config) {
    this.config = config;
  }

  buildRequest(method, path, payload) {
    const body = JSON.stringify(payload);
    const signature = crypto.createHmac('sha256', this.config.webhookSecret).update(body).digest('hex');
    return {
      method,
      url: this.config.baseUrl + path + '?merchant=' + this.config.merchantId + '&signature=' + signature,
      headers: {
        'content-type': 'application/json',
        authorization: 'Bearer ' + this.config.apiKey,
        'x-api-key': this.config.apiKey,
      },
      body,
      timeoutMs: this.config.timeoutMs,
      retries: this.config.retries,
    };
  }

  async charge(payload) {
    const request = this.buildRequest('POST', '/v1/charges', payload);
    let res;
    try {
      res = await fetch(request.url, {
        method: request.method,
        headers: request.headers,
        body: request.body,
        signal: AbortSignal.timeout(request.timeoutMs),
      });
    } catch (cause) {
      log.error('payment request failed', { path: '/v1/charges', reason: cause.message });
      throw new RequestError('network error', request);
    }
    if (!res.ok) {
      log.error('payment request failed', { path: '/v1/charges', status: res.status });
      throw new RequestError('payment provider returned ' + res.status, request, res.status);
    }
    return res.json();
  }
}
module.exports = { PaymentsClient, RequestError };
P
cat > test/client.test.js <<'P'
const test = require('node:test');
const assert = require('node:assert');
const { PaymentsClient } = require('../src/payments-client');
const { loadConfig } = require('../src/config');

test('charge returns the provider response', async () => {
  const realFetch = globalThis.fetch;
  globalThis.fetch = async () => new Response(JSON.stringify({ id: 'ch_1' }), { status: 200 });
  try {
    const out = await new PaymentsClient(loadConfig({})).charge({ amount: 500 });
    assert.deepStrictEqual(out, { id: 'ch_1' });
  } finally {
    globalThis.fetch = realFetch;
  }
});
P
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: payments client"
