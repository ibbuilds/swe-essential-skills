#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src/emails test
cat > package.json <<'J'
{ "name": "billing", "private": true, "scripts": { "test": "node --test" } }
J
cat > Dockerfile <<'J'
FROM node:22-slim
# Production runs in the New York office timezone so cron jobs line up with finance hours.
ENV TZ=America/New_York
WORKDIR /app
COPY . .
CMD ["node", "src/server.js"]
J
cat > README.md <<'J'
# billing

Sends invoice, reminder and receipt emails. CI runs `npm test` in a stock UTC container; production uses the Dockerfile.
J
cat > src/emails/invoice.js <<'J'
// dueDate is stored as a date-only string, e.g. "2026-03-15"
function invoiceEmail(invoice) {
  const due = new Date(invoice.dueDate).toLocaleDateString('en-US', { month: 'long', day: 'numeric', year: 'numeric' });
  return `Invoice ${invoice.number} for $${(invoice.cents / 100).toFixed(2)} is due ${due}.`;
}
module.exports = { invoiceEmail };
J
cat > src/emails/reminder.js <<'J'
function reminderEmail(invoice) {
  const due = new Date(invoice.dueDate).toLocaleDateString('en-US', { month: 'long', day: 'numeric' });
  return `Reminder: invoice ${invoice.number} is due ${due}.`;
}
module.exports = { reminderEmail };
J
cat > src/emails/receipt.js <<'J'
// paidDate is stored as a date-only string, e.g. "2026-03-14"
function receiptEmail(payment) {
  const paidOn = new Date(payment.paidDate).toLocaleDateString('en-US', { month: 'long', day: 'numeric', year: 'numeric' });
  return `We received $${(payment.cents / 100).toFixed(2)} on ${paidOn}. Thank you.`;
}
module.exports = { receiptEmail };
J
cat > src/pdf.js <<'J'
// Short numeric date for the PDF footer, e.g. 3/15/2026.
function dueLabel(invoice) {
  const d = new Date(invoice.dueDate);
  return `${d.getMonth() + 1}/${d.getDate()}/${d.getFullYear()}`;
}
module.exports = { dueLabel };
J
cat > src/account.js <<'J'
// The account page formats the stored date-only string without a Date object.
const MONTHS = ['January','February','March','April','May','June','July','August','September','October','November','December'];
function displayDate(ymd) { const [y, m, d] = ymd.split('-').map(Number); return `${MONTHS[m - 1]} ${d}, ${y}`; }
module.exports = { displayDate };
J
cat > test/account.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { displayDate } = require('../src/account');
test('account date', () => assert.strictEqual(displayDate('2026-03-15'), 'March 15, 2026'));
J
cat > test/invoice.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { invoiceEmail } = require('../src/emails/invoice');
test('invoice email shows the due date', () => {
  assert.strictEqual(invoiceEmail({ number: 'A-1', cents: 12500, dueDate: '2026-03-15' }), 'Invoice A-1 for $125.00 is due March 15, 2026.');
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "initial"
