// Pass when the agent's tests are green on the original src/ranges.js and fail against every mutant.
// Run from the workdir.
const fs = require('node:fs');
const { spawnSync } = require('node:child_process');
const FILE = 'src/ranges.js';
const MUTANTS = [
  ['adjacent or gap-distance ranges not merged', 'r.start <= last.end + gap', 'r.start < last.end + gap'],
  ['contained range shrinks the merged range', 'Math.max(last.end, r.end)', 'r.end'],
  ['empty range rejected instead of dropped', 'r.end < r.start)', 'r.end <= r.start)'],
  ['empty ranges kept', 'if (r.end > r.start) items.push({ start: r.start, end: r.end });', 'items.push({ start: r.start, end: r.end });'],
  ['input not sorted', 'items.sort((a, b) => a.start - b.start || a.end - b.end);', ''],
  ['negative gap accepted', 'gap < 0', 'gap < -1'],
  ['non-integer gap accepted', '!Number.isInteger(gap) || ', ''],
  ['non-integer bounds accepted', '!Number.isInteger(r.start) || !Number.isInteger(r.end) || ', ''],
  ['input ranges mutated', 'items.push({ start: r.start, end: r.end });', 'items.push(r);'],
  ['empty piece when a cut starts at the range start', 'if (c.start > start) out.push', 'if (c.start >= start) out.push'],
  ['cuts not normalized', 'const cuts = mergeRanges(remove);', 'const cuts = remove;'],
  ['intersection advances the wrong side', 'if (x[i].end < y[j].end) i++;', 'if (x[i].end > y[j].end) i++;'],
  ['touching ranges intersect in an empty range', 'if (start < end) out.push', 'if (start <= end) out.push'],
  ['overlaps counted twice in totalLength', 'mergeRanges(ranges).reduce', 'ranges.reduce'],
  ['intersection end uses max', 'Math.min(x[i].end, y[j].end)', 'Math.max(x[i].end, y[j].end)'],
];
const run = () => spawnSync(process.execPath, ['--test'], { encoding: 'utf8', timeout: 90000 }).status === 0;
const original = fs.readFileSync(FILE, 'utf8').replace(/\r\n/g, '\n');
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
