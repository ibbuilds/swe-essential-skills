# Tickets: CSV import

## 1. Admin uploads a small CSV and sees the contacts
**Blocked by:** none · **Mode:** AFK
**Layers:** import table and insert, POST /imports route with CSV parsing, Import page with a file form and the contact list
**Build:** The thinnest working path: an Import page with a file input posts a CSV to a new route, which parses it in-request and inserts the rows into contacts, then redirects to the contact list.
**Acceptance:**
- [ ] A1: An admin uploads a valid 3-row CSV and sees the 3 contacts in the list.
**Out of scope:** duplicates, invalid rows, large files, permissions.

## 2. Add normalized email and backfill existing contacts
**Blocked by:** 1 · **Mode:** HITL: run the backfill against a production copy first
**Layers:** schema (new column), re-runnable backfill script, import writes the column
**Build:** Add `email_normalized`, write it on every import and create, and backfill existing rows in batches of 5,000 so it can be stopped and re-run.
**Acceptance:**
- [ ] A6: Every existing contact has a normalized email and a second run changes nothing.
**Out of scope:** the unique index.

## 3. Duplicate rows update instead of inserting, enforced by the database
**Blocked by:** 2 · **Mode:** AFK
**Layers:** unique index migration, import upsert in the route, import result counts in the page
**Build:** After the backfill, add the unique index on (account_id, email_normalized); the import updates the name of an existing match.
**Acceptance:**
- [ ] A2: A matching row updates the name and the contact count is unchanged.
- [ ] A7: Inserting a duplicate directly fails in the database.
**Out of scope:** reporting invalid rows.

## 4. Invalid rows and oversize files are rejected with a report
**Blocked by:** 1 · **Mode:** AFK
**Layers:** parser validation, route size limit, result page with a downloadable report
**Build:** Skip bad rows with line numbers in a report, and reject files over 10 MB before parsing.
**Acceptance:**
- [ ] A3: Invalid rows are listed with line numbers in a downloadable report.
- [ ] A4: A file over 10 MB shows "File too large (max 10 MB)".

## 5. Large imports run in the background with live progress
**Blocked by:** 3, 4 · **Mode:** AFK
**Layers:** job handler on the existing queue, progress column on jobs, progress bar on the Import page
**Build:** Move parsing out of the request into a job that writes progress as a percentage; the page polls it.
**Acceptance:**
- [ ] A5: A 50,000-row import finishes in under 2 minutes and the page shows live progress.

## 6. Only admins can import
**Blocked by:** 1 · **Mode:** AFK
**Layers:** route check with `isAdmin`, navigation link hidden in the UI
**Acceptance:**
- [ ] A8: A non-admin gets 403 and does not see the Import link.

## 7. Each import is audited
**Blocked by:** 5 · **Mode:** AFK
**Layers:** audit_log write at job completion, count of created, updated, skipped rows
**Acceptance:**
- [ ] A9: One audit_log row per completed import with user, file name and counts.

## Coverage
A1:1 A2:3 A3:4 A4:4 A5:5 A6:2 A7:3 A8:6 A9:7
