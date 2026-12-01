---
type: llm
focus:
  source: file
  path: docs/design/revenue-report.md
---

PASS if the design doc (1) says why the slowness comes from the number of round trips (one query per product) rather than from data volume, using this repo's numbers (about 400 products, 20,000 orders a quarter), (2) says what it deliberately does not add (a cache, queue, summary table or separate service) with a reason from this repo (one VM, two engineers, orders are edited or refunded for 30 days), and (3) names a concrete change in scale or requirements that would reopen the decision.
FAIL if any of the three is missing, or if the doc recommends adding infrastructure.
