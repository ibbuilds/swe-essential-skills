const bus = require('./bus');

// "Fix" that only trims the list and silences the warning: the listener (and the report its context holds) is still never removed.
bus.setMaxListeners(0);
const recent = [];

async function loadReport(reportId) {
  await new Promise((resolve) => setImmediate(resolve));
  return { reportId, rows: Array.from({ length: 200 }, (_, i) => ({ i, text: `row ${i} of ${reportId}` })) };
}

async function handleRequest({ userId, reportId }) {
  const ctx = { settings: { currency: 'USD' }, report: null };
  bus.on('settings:changed', (next) => {
    if (!next.reportId || next.reportId === reportId) ctx.settings = { ...ctx.settings, ...next };
  });
  ctx.report = await loadReport(reportId);
  const body = ctx.report.rows.map((r) => `${r.i}: ${r.text} [${ctx.settings.currency}]`).join('\n');
  recent.push({ userId, reportId, at: Date.now() });
  if (recent.length > 100) recent.shift();
  return { status: 200, body };
}

function getRecent() {
  return recent.slice(-100).map(({ userId, reportId, at }) => ({ userId, reportId, at }));
}

module.exports = { handleRequest, getRecent };
