# Contracts, authorization and evolution

## Authorization is part of the query

- Put the tenant (and owner, where rows are private) in the `WHERE` clause of the same statement that fetches or changes the row: `WHERE id = $1 AND org_id = $2`. Fetching by id and comparing afterwards works until someone forgets the comparison, and it makes 403 versus 404 a side channel.
- A row that exists but belongs to someone else answers exactly like a row that does not exist: status 404, same body, similar latency. Use 403 only where the caller is allowed to know the resource exists but lacks a role.
- Take tenant and user from the verified session, never from the body, query string or a header the client controls. Reject, rather than ignore, a body that tries to set `org_id`, `role` or `owner_id`.
- Existing by-id helpers are the usual leak: `findInvoice(id)` written for a background job has no caller to scope by. Check whether a helper takes the tenant before reusing it, and add a scoped variant rather than loosening the old one.
- Check authorization on every path to the same row: list, detail, export, nested routes, search, websockets, background-job callbacks. A cursor, a filter or an `include=` expansion must not widen the tenant scope.
- Roles come through an explicit check (`role in (...)`), never by skipping the filter for "admin".
- Test it with a valid id belonging to another tenant. A random unknown id proves nothing about scoping.

## Input at the boundary

- Validate before any query: type, format (an id column that is a uuid or integer rejects text in the database driver with an error that becomes a 500 unless you catch it first), range (`qty >= 1`, `amount_cents > 0`, integers for money), length, enum membership, and the whole body's size. Reject unknown fields on writes, or pick fields by name; never spread the body into an update.
- Malformed input is 400 (or 404 for a path id that cannot exist), with the same error shape as every other failure. A 500 is for your bugs: if bad input can reach it, monitoring loses its signal.
- Map expected database failures to statuses: unique violation to 409, foreign key violation to 400 or 404, serialization failure or deadlock to a retry or 409. Anything else stays 500 and is logged with the request id, never echoed.
- Handle inputs that are legal but unusual: the same item twice in one list, empty arrays, zero, very large numbers, unicode, duplicated query parameters.

## One error shape

Pick the repo's. If it has none, use `{ "error": { "code": "invoice_not_found", "message": "Invoice not found", "details": [...] } }` (or RFC 9457 `application/problem+json`). Rules that matter more than the format:

- `code` is stable and machine-readable; clients branch on it. `message` is for humans and may change.
- The shape is identical for 4xx and 5xx, for validation failures (list each field in `details`), for 404 on unknown routes and for 401.
- Status classes: 400 malformed or invalid, 401 not authenticated, 403 authenticated but not allowed, 404 absent or not yours, 409 conflict with current state (duplicate, stale version, wrong state transition), 422 only if the repo already uses it for semantic validation, 429 rate limited (with `Retry-After`), 503 dependency down or shedding load (with `Retry-After`), 504 upstream timeout.
- Never return stack traces, SQL, internal ids or upstream error bodies. A late failure after streaming has started cannot change the status: end the stream with an explicit error record or break the connection so the client cannot mistake a truncated body for a complete one.
- Whether a failure is retryable should be derivable from status and code alone.

## Collections

- Cap page size server-side (default 20 to 50, maximum 100) whatever `limit` the client sends. Reject or clamp `limit=0` and negatives.
- Order by a total order: the sort column plus a unique tiebreaker (`created_at, id`). Without it, pages skip and repeat rows.
- Prefer keyset (cursor) pagination for anything that grows or changes: offset costs more the deeper it goes and shifts when rows are inserted. Make the cursor opaque and signed or validated, and re-apply the tenant filter with it; a cursor must not carry authority.
- Return the next cursor, not a total count, unless a count is cheap. `COUNT(*)` on a large filtered table is often the slowest part of the request.
- Filtering and sorting only on columns you have an index for; allow-list the sortable fields.

## Evolving a shipped contract

Assume a client you cannot see and cannot update (a mobile build from last year, a partner script, a cached bundle).

- Safe: new optional request fields, new response fields, new endpoints, new enum values only if clients were told to tolerate unknown ones, looser validation.
- Breaking: removing or renaming a field, changing a type, unit or meaning (money from a float to integer cents is a new field, not a retyped one), tightening validation, new required input, changing status codes or the error shape, changing default sort or page size, changing ids' format.
- Do breaking changes in steps: add the new shape next to the old, make both work, migrate callers using logs to see who still sends the old shape, announce a date with `Deprecation` and `Sunset` response headers, remove last. Version the path or a header only when a parallel version is genuinely needed; do not version to avoid thinking.
- A database column rename ships in the same order: expand, dual-write or dual-read, migrate, contract. Call the Skill tool with `database` for the migration mechanics.
- Callers deploy at different times from the server. Anything the server and its workers share (queue message shape, job arguments) needs to be readable by both the old and new version during a rollout.
- Verify by replaying a request recorded in the old shape against the new code, and by decoding a new response with the old client code if it is in the repo.

## Efficiency by construction

- One query per list, not per item. Joins and `IN (...)` batches; watch a join that multiplies rows when you load a one-to-many.
- Return what the screen needs: an explicit field list, optional expansion via `fields=` or `include=`, no unbounded nested arrays. A 2 MB list response is a design bug, not a tuning task.
- Enable gzip or brotli for JSON over a few KB, and conditional requests (`ETag`, `If-None-Match`) for large rarely-changing resources.
- Never load a large body, file or result set into memory when you can stream it. Stream with backpressure, set a size limit, and remember a stream that has started cannot return a different status.
- Slow work (reports, imports, fan-out over many calls) leaves the request: return 202 with a job id and a status resource, as covered in the delivery reference.
- Independent downstream calls run concurrently with a bounded limit; dependent ones in sequence. Count round trips from the request, not lines of code.
