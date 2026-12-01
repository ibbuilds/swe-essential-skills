# Acceptance that can be checked

An acceptance item is checkable when an engineer who never saw the conversation can write the test or the manual step from it alone, and two engineers would agree on pass or fail.

## Shape
`A<n>: Given <state with values>, when <action>, then <observable result>.` Observable means a response code and body, a stored value, an email sent or not sent, a charge made or not made, a number with a unit. Not a feeling ("works", "is fast", "is intuitive") and not an internal ("uses the cache").

| Vague | Checkable |
| --- | --- |
| Coupons work correctly | A1: Given a 50.00 invoice and a 20% coupon valid until 2026-12-31, when it is applied on 2026-12-31 at 23:30 in the customer zone, then the invoice total is 40.00 |
| Handles errors | A4: Given the provider times out after 10 s on export, then the job is retried twice and the user sees "Export failed, try again" with no partial file |
| Fast | A7: With 2,000 rows in the invoice list, page 1 (50 items) returns in under 300 ms at p95 on the staging benchmark |
| Secure | A8: A note containing <script>alert(1)</script> renders as text and runs no script |

## Cover these, not only the happy path
- Permission: the role that must be refused, and what it sees.
- Concurrency: two overlapping actors; exactly one charge or one winner.
- Existing data: the migration applied to rows that predate the feature leaves them unchanged.
- Failure: each external failure named in Decisions has an item.
- Numeric target: the data size, the percentile and the measurement point.
- Negative: the thing that must not happen (no email to someone without access, no second charge for the same invoice).

## Each item stands alone
- One behavior per item; if it has "and", split it unless both halves are one observation.
- Use the terms and identifiers from the spec's Terms section.
- Number items so tickets and tests can cite them. Never renumber after tickets exist; retire an item instead.
- An item you cannot state yet belongs under Open questions with what it blocks, not as a vague acceptance line.
