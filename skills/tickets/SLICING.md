# Slicing patterns

## Splitting a ticket that is too big
Split by behavior, and keep each piece crossing the layers it needs.
- **Workflow step**: submit, then review, then publish.
- **Rule or variant**: one validation, one role, one file type, one payment method at a time.
- **Happy path, then failures**: the error report, the retry, the rejected input are their own tickets.
- **Simple, then complex**: fixed value first, configurable second; one record first, bulk second.
- **Data case**: new rows first, existing rows second.
- **Operation**: create and read before update, delete and restore.
- **Quality target**: the feature, then the latency or scale target, only if the target needs its own work (an index, a background job, batching).

Then reread each piece: if a user cannot try it, it is a layer, not a slice.

## The single-layer tickets that are allowed
1. **Safe-deploy steps** that cannot ship together: add the column (nullable) and write it; backfill existing rows in batches and make it re-runnable; add the constraint after the backfill; remove the old form after every reader moved. Each is a ticket because each is deployed and verified on its own, and the order is a blocker chain.
2. **Spike**: a question that decides the design ("can the provider do X within the rate limit?"). State the question and the evidence that answers it. Time-box it and block the tickets that depend on the answer.
3. **Prefactor**: a behavior-preserving change that makes two or more later tickets small ("make the change easy, then make the easy change"). Its acceptance is that existing tests still pass and nothing user-visible changed. Skip it when only one ticket benefits; fold it in.
4. **Wide mechanical change** (rename a column, retype a shared symbol) whose edits cannot land green piecemeal: expand (add the new form beside the old), migrate callers in batches by package or directory, contract (delete the old form). Batches are blocked by the expand, and the contract by every batch.

Anything else single-layer is a smell: "create the tables", "build the API", "build the UI", "write the tests", "hardening", "polish".

## Dependencies worth checking
- **Data before constraint**: backfill, then unique index or NOT NULL.
- **Producer before consumer**: the route before the page that calls it, the event before the handler.
- **Gate before counter**: the check that rejects before the lockout that counts rejections.
- **Credential or key first**: a ticket that stores secrets waits on provisioning the key (HITL) and encrypts from the first write.
- **Flag before behavior**: a feature that must be dark in production ships behind its flag in ticket 1.
- **Parallel after the tracer**: independent variants and independent consumers of the same new capability should all be blocked only by the ticket that created it.

## Scope for agents
A ticket an agent will pick up alone needs: the behavior, the acceptance copied from the spec, the modules to extend, what not to touch, and how to run the check. Link the spec for the rest; do not paste it.
