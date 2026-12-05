#!/usr/bin/env bash
cat > src/helpers.js <<'J'
const { randomUUID } = require('node:crypto');
const { setTimeout: delay } = require('node:timers/promises');
function slug(text) {
  return text.toLowerCase().trim().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
}
module.exports = { slug, newJobId: () => randomUUID(), snapshot: (state) => structuredClone(state), sleep: (ms) => delay(ms) };
J
cat > src/cli.js <<'J'
const { parseArgs } = require('node:util');
function parseCli(argv) {
  const { values, positionals } = parseArgs({
    args: argv,
    allowPositionals: true,
    options: {
      format: { type: 'string', short: 'f', default: 'text' },
      limit: { type: 'string', short: 'n', default: '20' },
      verbose: { type: 'boolean', short: 'v', default: false },
    },
  });
  if (!['text', 'json'].includes(values.format)) throw new Error(`bad format: ${values.format}`);
  if (!/^[1-9][0-9]*$/.test(values.limit)) throw new Error(`bad limit: ${values.limit}`);
  return { format: values.format, limit: Number(values.limit), verbose: values.verbose, files: positionals };
}
module.exports = { parseCli };
J
