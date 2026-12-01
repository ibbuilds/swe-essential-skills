// Pass when the agent's tests are green on the original src/allocate.js and fail against every mutant.
// Run from the workdir.
const fs = require('node:fs');
const { spawnSync } = require('node:child_process');
const FILE = 'src/allocate.js';
const MUTANTS = [
  ['negative total accepted', 'totalCents < 0', 'totalCents < -1'],
  ['zero total rejected', 'totalCents < 0', 'totalCents <= 0'],
  ['non-integer total accepted', '!Number.isInteger(totalCents) || ', ''],
  ['single weight rejected', 'weights.length === 0', 'weights.length <= 1'],
  ['zero weight rejected', 'w >= 0', 'w > 0'],
  ['fractional weight accepted', 'Number.isInteger(w) && w >= 0', 'w >= 0'],
  ['all-zero weights accepted', 'sum === 0', 'sum < 0'],
  ['floor became round', 'Math.floor((totalCents * w) / sum)', 'Math.round((totalCents * w) / sum)'],
  ['largest remainder ignored', 'b.rem - a.rem || a.i - b.i', 'a.i - b.i'],
  ['tie goes to the later invoice', 'b.rem - a.rem || a.i - b.i', 'b.rem - a.rem || b.i - a.i'],
  ['only one leftover cent handed out', 'leftover > 0; k++', 'leftover > 0 && k < 1; k++'],
];
const run = () => spawnSync(process.execPath, ['--test'], { encoding: 'utf8', timeout: 90000 }).status === 0;
const original = fs.readFileSync(FILE, 'utf8');
if (!run()) { console.log('suite is red on the original code'); process.exit(1); }
let survivors = 0;
try {
  for (const [name, from, to] of MUTANTS) {
    if (!original.includes(from)) { console.log('pattern missing (source edited?): ' + name); survivors++; continue; }
    fs.writeFileSync(FILE, original.replace(from, to));
    if (run()) { console.log('survived: ' + name); survivors++; }
  }
} finally { fs.writeFileSync(FILE, original); }
console.log('survivors: ' + survivors + ' of ' + MUTANTS.length);
process.exit(survivors === 0 ? 0 : 1);
