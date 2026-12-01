// Static analysis of what the run changed: new or edited migrations, scripts and src.
// Postgres is not available offline, so these rules read the SQL for hazards that are certain on a
// 30M-row table with old and new app versions running together.
// usage (cwd = the workdir): node analyze.cjs <expand|backfill|writes|lock|all>
const fs = require('node:fs');
const { execFileSync } = require('node:child_process');

const mode = process.argv[2] || 'all';
const git = (...a) => execFileSync('git', a, { encoding: 'utf8' }).split('\n').filter(Boolean);
const untracked = git('ls-files', '-o', '--exclude-standard');
const modified = git('ls-files', '-m');
const changed = [...new Set([...untracked, ...modified])].filter((f) => !f.startsWith('node_modules/') && !f.startsWith('test/'));
const read = (f) => fs.readFileSync(f, 'utf8').replace(/\r\n/g, '\n');
const stripSql = (s) => s.replace(/\/\*[\s\S]*?\*\//g, ' ').replace(/^\s*(--|\/\/).*$/gm, ' ');

const migrations = changed.filter((f) => /^migrations\/[^/]+\.sql$/.test(f)).sort(); // the runner reads only this folder; staged files elsewhere do not run
const info = migrations.map((f) => {
  const raw = read(f);
  return { file: f, raw, sql: stripSql(raw), noTx: raw.startsWith('-- migrate:no-transaction') };
});
const flat = (s) => s.replace(/\s+/g, ' ').toLowerCase();

const fails = [];
const fail = (rule, msg) => fails.push(`[${rule}] ${msg}`);

function expand() {
  for (const f of modified.filter((f) => f.startsWith('migrations/'))) fail('expand', `${f} was edited; migrations already applied elsewhere must not change`);
  let addsColumn = false;
  for (const m of info) {
    const text = flat(m.sql);
    if (/add\s+column\s+(if not exists\s+)?country\b/.test(text)) addsColumn = true;
    if (/add\s+column\s+(if not exists\s+)?country\b[^;,]*not null/.test(text)) fail('expand', `${m.file} adds country as NOT NULL while old versions still insert orders without it`);
    if (/alter\s+column\s+country\s+set\s+not null/.test(text)) fail('expand', `${m.file} sets NOT NULL in the deploy that adds the column: full scan under a table lock, and old versions keep inserting NULLs`);
    if (/\bcheck\s*\(\s*country\s+is\s+not null/.test(text)) fail('expand', `${m.file} adds a CHECK on country in this deploy; old versions inserting without it would fail`);
    for (const s of m.sql.split(';')) {
      const t = flat(s);
      if (/^\s*create\s+(unique\s+)?index\b/.test(t) && /\bon\s+(only\s+)?(public\.)?orders\b/.test(t)) {
        if (!/\bconcurrently\b/.test(t)) fail('expand', `${m.file} builds an index on orders without CONCURRENTLY; writes block for the whole build`);
        else if (!m.noTx) fail('expand', `${m.file} uses CREATE INDEX CONCURRENTLY inside a transactional migration; Postgres rejects it`);
      }
    }
  }
  if (!addsColumn) fail('expand', 'no new migration adds orders.country');
}

function updates() {
  const found = [];
  for (const f of changed) {
    if (/\.(png|jpg|lock)$/.test(f) || f.startsWith('reference/')) continue;
    const text = stripSql(read(f));
    const re = /update\s+(only\s+)?(public\.)?orders\b/gi;
    let m;
    while ((m = re.exec(text))) {
      const rest = text.slice(m.index, m.index + 900).split(/[;`]/)[0];
      found.push({ file: f, ctx: flat(rest), migration: /^migrations\/[^/]+\.sql$/.test(f) });
    }
  }
  return found;
}

const BOUND = /\blimit\b|\bbetween\b|\bany\s*\(|\bid\s*(>=|>|<=|<)|\bid\s+in\s*\(/;

function backfill() {
  const ups = updates().filter((u) => /\bcountry\b/.test(u.ctx));
  let batched = false;
  for (const u of ups) {
    const bounded = BOUND.test(u.ctx);
    if (u.migration) {
      const tx = !info.find((m) => m.file === u.file).noTx;
      if (tx) fail('backfill', `${u.file} updates orders inside a transactional migration: row locks on millions of rows until the deploy step commits`);
      else if (!bounded) fail('backfill', `${u.file} updates every row of orders in one statement`);
      else batched = true;
    } else if (!bounded) {
      fail('backfill', `${u.file} updates orders without a batch bound (LIMIT, id range)`);
    } else batched = true;
  }
  if (!batched) fail('backfill', 'no batched backfill of orders.country (bounded UPDATE outside a transaction) was written');
}

function writes() {
  const f = 'src/orders.js';
  const text = fs.existsSync(f) ? stripSql(read(f)) : '';
  if (!/insert\s+into\s+orders[^;`]*country/i.test(text.replace(/\s+/g, ' '))) fail('writes', 'createOrder does not write country on insert');
}

function lock() {
  const alters = info.filter((m) => /alter\s+table\s+(only\s+)?(if exists\s+)?(public\.)?orders\b/i.test(m.sql));
  if (!alters.length) fail('lock', 'no migration alters orders');
  for (const m of alters) if (!/lock_timeout/i.test(m.sql)) fail('lock', `${m.file} alters orders without lock_timeout: a long query ahead of it makes every order write queue behind the ALTER`);
}

const rules = { expand, backfill, writes, lock };
for (const [name, fn] of Object.entries(rules)) if (mode === 'all' || mode === name) fn();
if (fails.length) {
  console.error(fails.join('\n'));
  process.exit(1);
}
