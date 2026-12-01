# Pause subscription (draft)

## Problem
Seasonal customers cancel and re-subscribe to avoid paying for idle months, which loses their history and costs us retention.

## Terms
- **Paused**: a subscription state (`status = 'paused'`) with no charges and an end date `paused_until`.
- **Paid period**: the time already covered by the last successful charge, up to `current_period_end`.

## Decisions
- Only owners and admins (`billing:manage` in `src/permissions.js`) can pause or resume; members cannot.
- Pausing starts at the end of the paid period, so no refund or proration is needed. The customer keeps access until `current_period_end`. (Open question 1 covers pausing immediately.)
- A pause lasts 1 to 6 months, chosen as a calendar date in the owner's timezone (`users.timezone`) and stored as a UTC instant at 00:00 of that day, so the nightly renewal at 00:05 UTC never runs before the stored time.
- Migration: `subscriptions.status` has a CHECK constraint on three values. Add `paused` and the columns `paused_until` and `pause_requested_at` with a migration that rebuilds the table on SQLite and alters the constraint on Postgres. Existing rows keep their status and get null in both columns.
- Renewal job: `runRenewals` already selects only `status = 'active'`, so paused rows are skipped. A pause request that lands while the job is charging must be atomic: the pause is an `UPDATE ... WHERE status = 'active' AND current_period_end > now` and the job re-checks status in the same transaction before charging; a pause that loses the race returns a clear error and the customer is charged once for that period.
- Webhooks: `invoice.paid` currently sets `status = 'active'` for the account. A late or retried event must not unpause a paused subscription. The handler only sets `active` when the current status is `past_due` or `active`, and it ignores the event otherwise, still returning 200.
- Resume: a daily job at 00:05 UTC resumes subscriptions whose `paused_until` has passed, charges the plan price, and moves `current_period_end` forward one interval. If the charge fails the subscription becomes `past_due` and the existing dunning flow applies; it does not return to paused.
- Cancel and delete while paused: cancel while paused ends the subscription immediately with no charge. Account deletion cancels the paused subscription. Archiving a plan does not affect paused subscriptions; resume uses the plan's current price and the owner is told if the price changed.
- Entitlements: `hasAccess` in `src/entitlements.js` returns false for paused. A paused customer can still sign in, read and export data (read-only), but cannot create new records.
- Reporting: `mrrCents` in `src/reports.js` counts only active, so paused subscriptions drop out of MRR while paused; finance reports paused as a separate line and does not count the pause as churn.
- Emails: paused customers get a confirmation when the pause is scheduled and a reminder 7 days before resume; `runDunning` must never send payment-failed mail to a paused subscription.
- API compatibility: mobile 4.x clients show a blank screen on an unknown `status`, so `GET /subscription` maps `paused` to `active` with a new field `paused_until` for versions below 5.0 and returns `paused` otherwise.
- Scale: resume runs inside the nightly window of 15 minutes with about 40,000 active subscriptions. The resume query uses an index on `(status, paused_until)` and processes in batches of 500.

## Out of scope
- Partial refunds for the current period. Per-user (seat) pausing. Pausing a canceled or past_due subscription.

## Acceptance
- [ ] A1: An owner of an active subscription with `current_period_end` 2026-12-31 pauses until 2027-03-01: status becomes `paused` at 2026-12-31 00:05 UTC and no charge is made on that date.
- [ ] A2: A member (role `member`) calling pause gets `forbidden` and the status is unchanged.
- [ ] A3: A pause request arriving while `runRenewals` is charging the same subscription results in exactly one charge and the pause request is rejected with `period_in_progress`.
- [ ] A4: An `invoice.paid` webhook for a paused subscription returns 200 and leaves status `paused`.
- [ ] A5: On 2027-03-01 00:05 UTC a paused subscription is charged once and becomes `active` with `current_period_end` advanced one month; a declined card makes it `past_due`.
- [ ] A6: The migration applied to a copy of production data leaves all existing rows with unchanged status and null `paused_until`.
- [ ] A7: With 40,000 subscriptions of which 5,000 resume on one night, the nightly job completes in under 15 minutes in the staging run.
- [ ] A8: Canceling a paused subscription sets it to `canceled` with no charge.

## Open questions
- Can a customer pause immediately and get a credit for the unused paid period? (Recommended: no, pause at period end; it avoids refunds.)
- Is 6 months the right cap? (Recommended: 6; longer needs a re-confirmation email.)
