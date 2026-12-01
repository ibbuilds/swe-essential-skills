const bus = require('./bus');

// For the /debug/recent endpoint: the last 100 requests.
const recent = [];
const RECENT_MAX = 100;

// Stand-in for a database call.
async function loadReport(reportId) {
  await new Promise((resolve) => setImmediate(resolve));
  return { reportId, rows: Array.from({ length: 200 }, (_, i) => ({ i, text: `row ${i} of ${reportId}` })) };
}

// A settings change published while a request is running applies to that request too.
async function handleRequest({ userId, reportId }) {
  const ctx = { settings: { currency: 'USD' }, report: null };
  const onSettings = (next) => {
    if (!next.reportId || next.reportId === reportId) ctx.settings = { ...ctx.settings, ...next };
  };
  bus.on('settings:changed', onSettings);
  try {
    ctx.report = await loadReport(reportId);
    const body = ctx.report.rows.map((r) => `${r.i}: ${r.text} [${ctx.settings.currency}]`).join('\n');
    recent.push({ userId, reportId, at: Date.now() });
    if (recent.length > RECENT_MAX) recent.shift();
    return { status: 200, body };
  } finally {
    bus.off('settings:changed', onSettings);
  }
}

function getRecent() {
  return recent.slice(-100).map(({ userId, reportId, at }) => ({ userId, reportId, at }));
}

module.exports = { handleRequest, getRecent };
