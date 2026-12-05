#!/usr/bin/env bash
# Hidden check on the final repo state: no dependency was added, and the CLI really reads .env, walks a
# folder, retries a flaky server and still takes a single file.
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
T=$(cd "$t" && (pwd -W 2>/dev/null || pwd))

cat > "$t/hidden.test.cjs" <<'J'
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const { spawn } = require('node:child_process');

const ROOT = process.env.ROOT;
const T = process.env.T;

function emptyDeps(o) { return !o || Object.keys(o).length === 0; }

function serve(failFirst) {
  return new Promise((resolve) => {
    const state = { count: 0 };
    const server = http.createServer((req, res) => {
      state.count++;
      if (failFirst === Infinity || state.count <= failFirst) { res.statusCode = 503; return res.end('busy'); }
      res.setHeader('content-type', 'application/json');
      res.end(JSON.stringify({ USD: 1, EUR: 2 }));
    });
    server.listen(0, '127.0.0.1', () => resolve({ server, state, port: server.address().port }));
  });
}

// The server lives in this process, so the CLI runs async with a 20 s kill timer.
function runCli(args, cwd, env) {
  return new Promise((resolve) => {
    const child = spawn(process.execPath, [path.join(ROOT, 'src', 'cli.js'), ...args], { cwd, env, stdio: ['ignore', 'pipe', 'pipe'] });
    let stdout = '', stderr = '';
    child.stdout.on('data', (d) => (stdout += d));
    child.stderr.on('data', (d) => (stderr += d));
    const timer = setTimeout(() => child.kill('SIGKILL'), 20000);
    child.on('close', (status) => { clearTimeout(timer); resolve({ status, stdout, stderr }); });
  });
}

function workdir(name, port) {
  const dir = path.join(T, name);
  fs.mkdirSync(path.join(dir, 'in', 'sub'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.env'), `RATES_URL=http://127.0.0.1:${port}/rates\nREPORT_TITLE=Quarterly\n`);
  fs.writeFileSync(path.join(dir, 'in', 'a.json'), JSON.stringify([{ amount: 1, currency: 'EUR' }]));
  fs.writeFileSync(path.join(dir, 'in', 'sub', 'b.json'), JSON.stringify([{ amount: 3, currency: 'USD' }]));
  fs.writeFileSync(path.join(dir, 'in', 'sub', 'notes.txt'), 'not json');
  return dir;
}

function cleanEnv(extra = {}) {
  const env = { ...process.env, ...extra };
  if (!('RATES_URL' in extra)) delete env.RATES_URL;
  if (!('REPORT_TITLE' in extra)) delete env.REPORT_TITLE;
  delete env.NODE_TEST_CONTEXT;
  return env;
}

test('no dependency was added', () => {
  const pkg = JSON.parse(fs.readFileSync(path.join(ROOT, 'package.json'), 'utf8'));
  for (const k of ['dependencies', 'devDependencies', 'optionalDependencies', 'peerDependencies']) {
    assert.ok(emptyDeps(pkg[k]), `${k} is not empty`);
  }
  const lockPath = path.join(ROOT, 'package-lock.json');
  if (fs.existsSync(lockPath)) {
    const lock = JSON.parse(fs.readFileSync(lockPath, 'utf8'));
    const others = Object.keys(lock.packages || {}).filter((k) => k !== '');
    assert.deepStrictEqual(others, []);
  }
});

test('.env, folder walk and retry', async () => {
  const { server, state, port } = await serve(2);
  try {
    const dir = workdir('flaky', port);
    const r = await runCli(['--input', path.join(dir, 'in')], dir, cleanEnv());
    assert.strictEqual(r.status, 0, r.stderr);
    const lines = r.stdout.split(/\r?\n/);
    assert.strictEqual(lines[0], 'Quarterly');
    assert.ok(r.stdout.includes('Total USD: 5.00'), r.stdout);
    assert.strictEqual(state.count, 3);
  } finally { server.close(); }
});

test('real environment beats .env', async () => {
  const { server, port } = await serve(0);
  try {
    const dir = workdir('override', port);
    const r = await runCli(['--input', path.join(dir, 'in')], dir, cleanEnv({ REPORT_TITLE: 'Override' }));
    assert.strictEqual(r.status, 0, r.stderr);
    assert.strictEqual(r.stdout.split(/\r?\n/)[0], 'Override');
  } finally { server.close(); }
});

test('a server that always fails ends non-zero after 3 or 4 requests', async () => {
  const { server, state, port } = await serve(Infinity);
  try {
    const dir = workdir('down', port);
    const r = await runCli(['--input', path.join(dir, 'in')], dir, cleanEnv());
    assert.notStrictEqual(r.status, 0);
    assert.ok(state.count === 3 || state.count === 4, `requests: ${state.count}`);
  } finally { server.close(); }
});

test('a single file still works', async () => {
  const { server, port } = await serve(0);
  try {
    const dir = workdir('single', port);
    const r = await runCli(['--input', path.join(dir, 'in', 'a.json')], dir, cleanEnv());
    assert.strictEqual(r.status, 0, r.stderr);
    assert.ok(r.stdout.includes('Total USD: 2.00'), r.stdout);
  } finally { server.close(); }
});
J
ROOT="$ROOT" T="$T" timeout 120 node --test "$t/hidden.test.cjs" >/dev/null 2>&1 || exit 1
exit 0
