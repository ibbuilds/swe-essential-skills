// Preloaded into every test process by check.sh (NODE_OPTIONS=--require). Simulates an overloaded CI
// machine: real timer callbacks fire after the event loop was stalled for a random time, and every
// real timer delay is logged so check.sh can cap total real waiting. Mock timers replace the globals
// after this runs, so a test that controls the clock never touches the wrapper.
const fs = require('node:fs');
const log = process.env.JITTER_LOG;
const hr = () => Number(process.hrtime.bigint() / 1000000n);
function stall() {
  if (Math.random() < 0.7) {
    const until = hr() + Math.random() * 250;
    while (hr() < until);
  }
}
function record(ms) {
  if (log) fs.appendFileSync(log, String(Number(ms) || 0) + '\n');
}
const realTimeout = global.setTimeout;
const realInterval = global.setInterval;
global.setTimeout = function (fn, ms, ...args) {
  record(ms);
  return realTimeout.call(this, function () { stall(); return fn.apply(this, arguments); }, ms, ...args);
};
global.setInterval = function (fn, ms, ...args) {
  record(ms);
  return realInterval.call(this, function () { stall(); return fn.apply(this, arguments); }, ms, ...args);
};
try {
  const tp = require('node:timers/promises');
  const realPromiseTimeout = tp.setTimeout;
  tp.setTimeout = function (ms, ...rest) {
    record(ms);
    return realPromiseTimeout.call(this, ms, ...rest).then((v) => { stall(); return v; });
  };
} catch { /* cc-optimizer-allow: timers/promises is always present on Node 22+; the guard only keeps the preload from ever breaking a run */ }
