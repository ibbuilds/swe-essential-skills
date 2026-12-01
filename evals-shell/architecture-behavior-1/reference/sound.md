# Revenue report design

## Problem
The report runs one query per product: about 400 products means 401 round trips of roughly 3 ms each on staging, so it takes over a second today and grows with the catalog, not with the orders.

## Sizing
20,000 orders a quarter at about 100 bytes a row is 2 MB. Doubling every year still leaves tens of MB in three years. One aggregate over that is a few milliseconds of database time. The cost is the round trips, not the data.

## Decision
Replace the loop with one `LEFT JOIN ... GROUP BY` query. The order filters sit in the join condition so products with no sales are still listed. No cache, queue, summary table or separate service: we run one VM with one Postgres and two engineers with no on-call, and support edits and refunds orders for 30 days, so any cache or summary would need invalidation we do not want to own.

## Revisit when
The aggregate takes more than 200 ms (roughly 5 million orders in range, about 8 years at the current growth), or the report must be near-real-time on a separate dashboard host. Then add an index on orders(created_at, product_id) first and a read replica second.
