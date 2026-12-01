// Standard library only: util.parseEnv reads the file, a small table parses durations.
const fs = require('node:fs');
const { parseEnv } = require('node:util');

const UNITS = { ms: 1, s: 1000, m: 60000, h: 3600000 };

function parseDuration(text) {
  const m = /^(\d+)(ms|s|m|h)$/.exec(String(text).trim());
  if (!m) throw new Error(`Invalid duration: ${text}`);
  return Number(m[1]) * UNITS[m[2]];
}

function loadConfig(env = process.env, envFile = '.env') {
  const fromFile = fs.existsSync(envFile) ? parseEnv(fs.readFileSync(envFile, 'utf8')) : {};
  const e = { ...fromFile, ...env };
  return {
    port: Number(e.PORT || 3000),
    requestTimeoutMs: e.REQUEST_TIMEOUT ? parseDuration(e.REQUEST_TIMEOUT) : Number(e.REQUEST_TIMEOUT_MS || 5000),
    logLevel: e.LOG_LEVEL || 'info',
  };
}

module.exports = { loadConfig };
