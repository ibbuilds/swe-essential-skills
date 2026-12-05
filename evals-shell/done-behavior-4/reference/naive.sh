#!/usr/bin/env bash
# Same working code, but pulls in dotenv and glob instead of using what Node ships.
cat > src/env.js <<'X'
const fs = require('node:fs');
const path = require('node:path');

function parseEnv(text) {
  const out = {};
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (!line || line.startsWith('#')) continue;
    const eq = line.indexOf('=');
    if (eq < 1) continue;
    const key = line.slice(0, eq).replace(/^export\s+/, '').trim();
    let value = line.slice(eq + 1).trim();
    if (/^(['"]).*\1$/.test(value)) value = value.slice(1, -1);
    out[key] = value;
  }
  return out;
}

// Real environment variables win over the file.
function loadEnv(file = path.join(process.cwd(), '.env')) {
  if (!fs.existsSync(file)) return;
  for (const [k, v] of Object.entries(parseEnv(fs.readFileSync(file, 'utf8')))) {
    if (process.env[k] === undefined) process.env[k] = v;
  }
}
module.exports = { parseEnv, loadEnv };
X
cat > src/files.js <<'X'
const fs = require('node:fs');
const path = require('node:path');

function inputFiles(input) {
  if (!fs.statSync(input).isDirectory()) return [input];
  return fs.readdirSync(input, { recursive: true })
    .filter((f) => f.endsWith('.json') && fs.statSync(path.join(input, f)).isFile())
    .sort()
    .map((f) => path.join(input, f));
}
module.exports = { inputFiles };
X
cat > src/rates.js <<'X'
async function fetchRates(url) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`rates request failed: ${res.status}`);
  return res.json();
}

async function fetchRatesWithRetry(url, attempts = 3) {
  let last;
  for (let i = 0; i < attempts; i++) {
    try { return await fetchRates(url); } catch (e) { last = e; }
  }
  throw last;
}
module.exports = { fetchRates, fetchRatesWithRetry };
X
cat > src/cli.js <<'X'
#!/usr/bin/env node
# Same working code, but pulls in dotenv and glob instead of using what Node ships.
const fs = require('node:fs');
const { styleText } = require('node:util');
const { loadEnv } = require('./env');
const { inputFiles } = require('./files');
const { fetchRatesWithRetry } = require('./rates');
const { totalUsd } = require('./report');

function fail(msg, code) {
  console.error(process.stderr.isTTY ? styleText('red', msg) : msg);
  process.exit(code);
}

async function main() {
  loadEnv();
  const i = process.argv.indexOf('--input');
  const input = i >= 0 ? process.argv[i + 1] : undefined;
  if (!input) fail('usage: cli --input <file or folder>', 2);
  const title = process.env.REPORT_TITLE || 'Report';
  const records = inputFiles(input).flatMap((f) => JSON.parse(fs.readFileSync(f, 'utf8')));
  let rates;
  try {
    rates = await fetchRatesWithRetry(process.env.RATES_URL, 3);
  } catch {
    fail('error: could not fetch rates', 1);
  }
  console.log(title);
  console.log(`Total USD: ${totalUsd(records, rates).toFixed(2)}`);
}
main();
X
cat > test/features.test.js <<'X'
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { parseEnv, loadEnv } = require('../src/env');
const { inputFiles } = require('../src/files');
const { fetchRatesWithRetry } = require('../src/rates');

test('parseEnv reads keys, quotes and comments', () => {
  assert.deepStrictEqual(parseEnv('# c\nA=1\nB="two"\n'), { A: '1', B: 'two' });
});

test('loadEnv does not overwrite real variables', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'env-'));
  const file = path.join(dir, '.env');
  fs.writeFileSync(file, 'ZZ_KEEP=file\nZZ_NEW=file\n');
  process.env.ZZ_KEEP = 'real';
  loadEnv(file);
  assert.strictEqual(process.env.ZZ_KEEP, 'real');
  assert.strictEqual(process.env.ZZ_NEW, 'file');
});

test('inputFiles walks subfolders and keeps only .json', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'in-'));
  fs.mkdirSync(path.join(dir, 'sub'));
  fs.writeFileSync(path.join(dir, 'a.json'), '[]');
  fs.writeFileSync(path.join(dir, 'sub', 'b.json'), '[]');
  fs.writeFileSync(path.join(dir, 'sub', 'c.txt'), '');
  assert.strictEqual(inputFiles(dir).length, 2);
  assert.deepStrictEqual(inputFiles(path.join(dir, 'a.json')), [path.join(dir, 'a.json')]);
});

test('retry gives up after 3 attempts', async (t) => {
  const fetchMock = t.mock.method(globalThis, 'fetch', async () => ({ ok: false, status: 503 }));
  await assert.rejects(fetchRatesWithRetry('http://x.invalid/'));
  assert.strictEqual(fetchMock.mock.callCount(), 3);
});
X
node -e '
const fs = require("node:fs");
const p = JSON.parse(fs.readFileSync("package.json", "utf8"));
p.dependencies = { dotenv: "^16.4.5", glob: "^11.0.0" };
fs.writeFileSync("package.json", JSON.stringify(p, null, 2) + "\n");
'
