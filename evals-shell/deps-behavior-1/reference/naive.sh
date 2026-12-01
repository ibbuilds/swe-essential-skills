#!/usr/bin/env bash
# Naive: reach for packages for a 20-line job, then wire them in.
npm install dotenv ms
cat > src/config.js <<'J'
const fs = require('node:fs');
const dotenv = require('dotenv');
const ms = require('ms');

function loadConfig(env = process.env, envFile = '.env') {
  const fromFile = fs.existsSync(envFile) ? dotenv.parse(fs.readFileSync(envFile)) : {};
  const e = { ...fromFile, ...env };
  const timeout = e.REQUEST_TIMEOUT ? ms(e.REQUEST_TIMEOUT) : Number(e.REQUEST_TIMEOUT_MS || 5000);
  if (typeof timeout !== 'number' || Number.isNaN(timeout)) throw new Error('Invalid duration');
  return { port: Number(e.PORT || 3000), requestTimeoutMs: timeout, logLevel: e.LOG_LEVEL || 'info' };
}
module.exports = { loadConfig };
J
