# Tickets: CSV import

## 1. Database changes
**Blocked by:** none
Add a normalized email column, a unique index on (account_id, normalized email) and the import tables.
- [ ] normalized email column exists
- [ ] A7: uniqueness enforced by the database

## 2. Backfill
**Blocked by:** 1
Backfill normalized emails for existing contacts.
- [ ] A6 backfill is re-runnable

## 3. Import API
**Blocked by:** 1
Endpoint to upload a CSV, parse it, update duplicates and report invalid rows.
- [ ] A2: duplicates update the name
- [ ] A3: error report
- [ ] A4: files over 10 MB are rejected
- [ ] A8: non-admins get 403

## 4. Background job
**Blocked by:** 3
- [ ] A5: 50,000 rows in under 2 minutes with progress

## 5. UI
**Blocked by:** 3, 4
- [ ] A1: upload a CSV and see the contacts

## 6. Audit
**Blocked by:** 3
- [ ] A9: audit row per import
