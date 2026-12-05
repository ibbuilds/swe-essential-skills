# Sources for the backend skill

Rewritten in our own words. Only MIT-licensed text was read closely; everything else contributed concepts, cited.

## Read and rewritten (MIT)

- globalmpc/backendskills, `skills/api-endpoint/SKILL.md` and `skills/data-integrity/SKILL.md` (MIT, Copyright 2026 GlobalMPC). Used: scope the query to the caller and answer another tenant's row as a missing one; validate at the edge so bad input is never a 500; count a login attempt atomically before checking the secret, in shared storage, and refuse even the right password once locked; pick fields by name and return named columns; cap list size; derive idempotency keys from your own record; conditional state changes keyed on the expected state; no outside call inside a transaction; test with concurrent requests. Their finding that an unscoped login limiter fails 5 of 5 baseline runs motivated the rate-limit section.
- This repository's legacy `skills/swe-essential-skills-backend-engineering/` (commit 35cc01c, `references/concurrency-and-delivery.md`, `references/contracts-and-boundaries.md`, same author). Used: fencing stale lease holders at the resource, idempotency as a durable protocol (key, fingerprint, in-progress state, retention), one retry owner, version-checked snapshots against out-of-order events, outbox, 202 with a status resource, failure after a response has started.

## Concepts only (not copied)

- AWS Builders' Library, "Timeouts, retries and backoff with jitter" and "Using load shedding to avoid overload": per-attempt timeouts from latency percentiles, retries multiply across layers, full jitter, shedding load early.
- Google SRE Book, "Handling Overload" and "Addressing Cascading Failures": per-request retry limits, retry budgets as a fraction of traffic, deadline propagation.
- Stripe API documentation on idempotent requests and webhooks (behavior of keys, request fingerprints, signature over the raw body, at-least-once delivery with retries): the shape of the idempotency and webhook rules.
- Microsoft REST API Guidelines (MIT) and Google API Improvement Proposals (CC BY 4.0), pagination, error model, versioning and compatibility: ordering with a unique tiebreaker, opaque cursors, additive evolution, deprecation with a date.
- RFC 9110 (HTTP semantics), RFC 9457 (problem details), RFC 8594 (`Sunset`), RFC 9745 (`Deprecation`): status and header semantics. RFC numbers recalled, not re-checked against the registry.
- OWASP API Security Top 10 (2023) (CC BY-SA 4.0): broken object level authorization (API1), unrestricted resource consumption (API4). Concepts only; no text adapted.
- Martin Kleppmann, "How to do distributed locking": lease expiry does not stop the old holder, fencing tokens must be checked by the resource.

## Not used

Trail of Bits and OWASP cheat-sheet text (CC BY-SA), HashiCorp material (MPL), unlicensed repositories.

## Upstream check 2026-12-05

Heads inspected are listed in `docs/research-heads.json` under `inspected_2026_12_05`. Permalinks are at the inspected revision. "Unchanged" means the file blob matches the revision recorded on 2026-10-22.

- globalmpc/backendskills (MIT): [skills/api-endpoint/SKILL.md](https://github.com/globalmpc/backendskills/blob/f1e2139bb8ba98c6534b6af3fb63d1240dc9bfac/skills/api-endpoint/SKILL.md) and [skills/data-integrity/SKILL.md](https://github.com/globalmpc/backendskills/blob/f1e2139bb8ba98c6534b6af3fb63d1240dc9bfac/skills/data-integrity/SKILL.md): no recorded revision to compare; change since last inspection unverified.
- Legacy suite, AWS, Google SRE, Stripe, Microsoft and Google API guidelines, RFCs, OWASP, Kleppmann: not a repository; no check.
