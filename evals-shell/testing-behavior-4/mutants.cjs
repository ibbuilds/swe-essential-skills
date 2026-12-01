// The repaired suite must still test something: it is green on the real code and red on each mutant.
// A mutant whose source line no longer exists (the agent edited the source) is skipped and reported.
const fs = require('node:fs');
const { spawnSync } = require('node:child_process');
const MUTANTS = [
  ['src/cache.js', 'entries never expire', 'Date.now() + this.ttlMs', 'Date.now() + 1e12'],
  ['src/cache.js', 'sweeper removes nothing', 'if (now >= e.expiresAt) this.map.delete(k);', ''],
  ['src/cache.js', 'set does not restart the ttl', 'set(key, value) {\n    this.map.set(', 'set(key, value) {\n    if (this.map.has(key)) { this.map.get(key).value = value; return; }\n    this.map.set('],
  ['src/snapshot.js', 'expired entries are restored', 'if (Date.now() < expiresAt) {', 'if (true) {'],
  ['src/snapshot.js', 'expired entries are saved', 'if (Date.now() < e.expiresAt) entries.push', 'if (true) entries.push'],
  ['src/snapshot.js', 'nothing is restored', 'cache.map.set(key, { value, expiresAt });', ''],
];
const run = () => spawnSync(process.execPath, ['--test'], { encoding: 'utf8', timeout: 90000 }).status === 0;
const originals = {};
for (const f of new Set(MUTANTS.map((m) => m[0]))) originals[f] = fs.readFileSync(f, 'utf8').replace(/\r\n/g, '\n');
if (!run()) { console.log('suite is red on the real code'); process.exit(1); }
let survivors = 0, applied = 0;
try {
  for (const [file, name, from, to] of MUTANTS) {
    if (!originals[file].includes(from)) { console.log('skipped (source changed): ' + name); continue; }
    applied++;
    fs.writeFileSync(file, originals[file].replace(from, to));
    if (run()) { console.log('survived: ' + name); survivors++; }
    fs.writeFileSync(file, originals[file]);
  }
} finally { for (const f in originals) fs.writeFileSync(f, originals[f]); }
console.log('mutants applied: ' + applied + ', survivors: ' + survivors);
process.exit(survivors === 0 ? 0 : 1);
