#!/usr/bin/env bash
set -euo pipefail
G() { git -c user.name=dev -c user.email=dev@example.invalid "$@"; }
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "billing", "private": true, "scripts": { "test": "node --test" } }
J
cat > README.md <<'J'
# billing

Subscription billing service for the Fieldnote SaaS.

- Renewals run once a day from cron at 00:05 UTC (`src/renewals.js`). Production has about 40,000
  active subscriptions; the job has to finish inside the nightly maintenance window (15 minutes).
- Payment provider webhooks arrive at `src/webhooks.js`. The provider retries a webhook until we
  return 200, and can deliver events late or out of order.
- Prices are per plan, per account, charged at the start of each billing period.
- Dev and tests run on SQLite; production runs Postgres. Keep SQL portable.
J
cat > src/schema.sql <<'J'
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  timezone TEXT NOT NULL DEFAULT 'UTC'
);
CREATE TABLE IF NOT EXISTS accounts (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  deleted_at TEXT
);
CREATE TABLE IF NOT EXISTS memberships (
  account_id INTEGER NOT NULL REFERENCES accounts(id),
  user_id INTEGER NOT NULL REFERENCES users(id),
  role TEXT NOT NULL CHECK (role IN ('owner', 'admin', 'member')),
  PRIMARY KEY (account_id, user_id)
);
CREATE TABLE IF NOT EXISTS plans (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  price_cents INTEGER NOT NULL,
  billing_interval TEXT NOT NULL CHECK (billing_interval IN ('month', 'year')),
  archived INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS subscriptions (
  id INTEGER PRIMARY KEY,
  account_id INTEGER NOT NULL REFERENCES accounts(id),
  plan_id INTEGER NOT NULL REFERENCES plans(id),
  status TEXT NOT NULL CHECK (status IN ('active', 'past_due', 'canceled')),
  current_period_end TEXT NOT NULL,
  cancel_at_period_end INTEGER NOT NULL DEFAULT 0,
  deleted_at TEXT
);
J
cat > src/db.js <<'J'
const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');
const db = new DatabaseSync(process.env.DB_PATH || ':memory:');
db.exec(fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf8'));
module.exports = db;
J
cat > src/payments.js <<'J'
// Thin wrapper over the payment provider SDK. Throws PaymentError when the card is declined.
class PaymentError extends Error {}
async function charge(accountId, cents, idempotencyKey) {
  throw new Error('provider SDK not available in this checkout');
}
module.exports = { charge, PaymentError };
J
cat > src/permissions.js <<'J'
const db = require('./db');
// 'billing:manage' (change plan, cancel) is allowed for owners and admins only.
function can(userId, accountId, action) {
  const m = db.prepare('SELECT role FROM memberships WHERE user_id = ? AND account_id = ?').get(userId, accountId);
  if (!m) return false;
  if (action === 'billing:manage') return m.role === 'owner' || m.role === 'admin';
  return true;
}
module.exports = { can };
J
cat > src/subscriptions.js <<'J'
const db = require('./db');
const { can } = require('./permissions');

function getForAccount(accountId) {
  return db.prepare('SELECT * FROM subscriptions WHERE account_id = ? AND deleted_at IS NULL').get(accountId);
}

// Cancel takes effect at the end of the paid period; the renewals job does the actual cancel.
function cancel(userId, accountId) {
  if (!can(userId, accountId, 'billing:manage')) throw new Error('forbidden');
  db.prepare('UPDATE subscriptions SET cancel_at_period_end = 1 WHERE account_id = ? AND deleted_at IS NULL').run(accountId);
}
module.exports = { getForAccount, cancel };
J
cat > src/renewals.js <<'J'
const db = require('./db');
const { charge, PaymentError } = require('./payments');

function addInterval(iso, interval) {
  const d = new Date(iso);
  if (interval === 'year') d.setUTCFullYear(d.getUTCFullYear() + 1);
  else d.setUTCMonth(d.getUTCMonth() + 1);
  return d.toISOString();
}

// Cron entry point, 00:05 UTC. Renews every active subscription whose period has ended.
async function runRenewals(now = new Date()) {
  const due = db.prepare(
    `SELECT s.*, p.price_cents, p.billing_interval FROM subscriptions s JOIN plans p ON p.id = s.plan_id
     WHERE s.status = 'active' AND s.deleted_at IS NULL AND s.current_period_end <= ?`
  ).all(now.toISOString());
  for (const s of due) {
    if (s.cancel_at_period_end) {
      db.prepare("UPDATE subscriptions SET status = 'canceled' WHERE id = ?").run(s.id);
      continue;
    }
    try {
      await charge(s.account_id, s.price_cents, `renew-${s.id}-${s.current_period_end}`);
      db.prepare('UPDATE subscriptions SET current_period_end = ? WHERE id = ?')
        .run(addInterval(s.current_period_end, s.billing_interval), s.id);
    } catch (e) {
      if (!(e instanceof PaymentError)) throw e;
      db.prepare("UPDATE subscriptions SET status = 'past_due' WHERE id = ?").run(s.id);
    }
  }
}
module.exports = { runRenewals, addInterval };
J
cat > src/webhooks.js <<'J'
const db = require('./db');

// Provider events: invoice.paid, invoice.payment_failed.
function handleEvent(event) {
  if (event.type === 'invoice.paid') {
    db.prepare("UPDATE subscriptions SET status = 'active', current_period_end = ? WHERE account_id = ? AND deleted_at IS NULL")
      .run(event.period_end, event.account_id);
  } else if (event.type === 'invoice.payment_failed') {
    db.prepare("UPDATE subscriptions SET status = 'past_due' WHERE account_id = ? AND deleted_at IS NULL").run(event.account_id);
  }
  return 200;
}
module.exports = { handleEvent };
J
cat > src/entitlements.js <<'J'
const db = require('./db');
// Gate for the product: can this account use paid features right now?
function hasAccess(accountId) {
  const s = db.prepare('SELECT status FROM subscriptions WHERE account_id = ? AND deleted_at IS NULL').get(accountId);
  return !!s && (s.status === 'active' || s.status === 'past_due');
}
module.exports = { hasAccess };
J
cat > src/reports.js <<'J'
const db = require('./db');
// Finance dashboards. MRR counts every active subscription at its plan price (yearly plans divided by 12).
function mrrCents() {
  const rows = db.prepare(
    `SELECT p.price_cents, p.billing_interval FROM subscriptions s JOIN plans p ON p.id = s.plan_id
     WHERE s.status = 'active' AND s.deleted_at IS NULL`).all();
  return rows.reduce((sum, r) => sum + (r.billing_interval === 'year' ? r.price_cents / 12 : r.price_cents), 0);
}
// Churn: subscriptions that went to 'canceled' this month divided by active at month start.
module.exports = { mrrCents };
J
cat > src/dunning.js <<'J'
const db = require('./db');
const { enqueueEmail } = require('./mail');
// Daily: remind owners of past_due subscriptions on days 1, 3 and 7; cancel after day 14.
// Any subscription that is not 'active' and not 'past_due' gets no email.
function runDunning(now = new Date()) {
  const rows = db.prepare("SELECT * FROM subscriptions WHERE status = 'past_due' AND deleted_at IS NULL").all();
  for (const s of rows) enqueueEmail(s.account_id, 'payment-failed', { subscriptionId: s.id });
}
module.exports = { runDunning };
J
cat > src/mail.js <<'J'
const sent = [];
function enqueueEmail(accountId, template, vars) { sent.push({ accountId, template, vars }); }
module.exports = { enqueueEmail, sent };
J
cat > src/api.js <<'J'
const { getForAccount } = require('./subscriptions');
// JSON for GET /subscription. The mobile app (versions 4.x, still about 15% of active users) switches on
// `status` with a fixed list ('active', 'past_due', 'canceled') and shows a blank screen for anything else.
function serialize(accountId) {
  const s = getForAccount(accountId);
  return s && { id: s.id, status: s.status, renews_at: s.current_period_end, cancel_at_period_end: !!s.cancel_at_period_end };
}
module.exports = { serialize };
J
cat > test/subscriptions.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const db = require('../src/db');
const { cancel, getForAccount } = require('../src/subscriptions');
test('owner can cancel at period end', () => {
  db.exec("INSERT INTO users (id, email) VALUES (1, 'a@x.test')");
  db.exec("INSERT INTO accounts (id, name) VALUES (1, 'Acme')");
  db.exec("INSERT INTO memberships VALUES (1, 1, 'owner')");
  db.exec("INSERT INTO plans VALUES (1, 'Team', 4900, 'month', 0)");
  db.exec("INSERT INTO subscriptions (id, account_id, plan_id, status, current_period_end) VALUES (1, 1, 1, 'active', '2026-12-31T00:00:00.000Z')");
  cancel(1, 1);
  assert.strictEqual(getForAccount(1).cancel_at_period_end, 1);
});
J
G add -A
G commit -qm "feat: subscriptions, renewals and webhooks"
