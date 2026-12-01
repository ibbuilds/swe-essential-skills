# Document comments with @mentions (draft)

## Terms
- **Comment**: one message by one user on a document. **Thread**: a comment and its replies; resolving applies to the thread. The legacy `docs.reviewer_notes` text is "reviewer notes", not comments.

## Decisions
- Permissions: owners and editors can comment, resolve and delete any comment; viewers can comment and delete their own. Share-link visitors (`share_links`, anonymous viewers) can read comments but cannot write, so there is no unauthenticated write surface.
- Anchoring: a comment is anchored to a paragraph by a stored quote of up to 120 characters plus the `revision` it was made on. When a later save changes or removes that text, the comment shows as "outdated" and stays attached to the document; it is never silently moved.
- Sanitization: comment bodies are markdown rendered with `renderMarkdown` from `src/render.js`, the same allowlist as documents, so a comment with a script tag renders as text. The body is stored raw and rendered on read.
- Deletion: comments belong to the document. A soft-deleted document keeps its comments (restore brings them back); `purge()` deletes them in the same transaction as the document, before the document row, so the foreign key holds on Postgres.
- Erasure: `eraseUser` also replaces the author of that user's comments with "Deleted user" and removes their mentions. Comment text stays, because other people's threads depend on it, unless the user asks for deletion of their comments, in which case their comments are deleted and replies stay.
- Mentions: only users with access to the document can be mentioned (autocomplete lists collaborators only). Mentioning a typed name without access creates no mention and shows an inline "not shared with this person" notice; no email goes to them, so no title or excerpt leaks.
- Notifications: one email per mentioned user per thread per 10 minutes (batched into a digest), enqueued through `enqueueEmail`. Because the queue drains at 100 per minute and drops anything older than 5 minutes, mention emails are written to a durable outbox and enqueued in batches of 50 per minute.
- Existing data: `reviewer_notes` stay in place and read-only after launch, shown above the comment panel. No migration of notes into comments in v1.
- Search: comments are not added to the search index in v1, so a snippet can never expose a comment to someone who can search but not read the thread.
- Export: exports include no comments by default; an owner or editor can tick "include comments" and then only unresolved threads are exported.
- Duplicate: "Make a copy" does not copy comments, since they carry other people's names and mentions; reviewer notes are still copied as today.
- Activity feed: posting and resolving a comment each create a feed event for the document's collaborators; replies do not, to avoid noise.
- Scale and performance: comments are listed 50 per page by cursor, newest thread first, with an index on `(doc_id, created_at)`. On a document with 2,000 comments the first page returns in under 300 ms at p95.

## Out of scope
- Real-time presence, reactions, comment editing history, emailing people who are not users.

## Acceptance
- [ ] A1: An editor posts a comment with `<script>alert(1)</script>`; the reader's page shows the text escaped and runs no script.
- [ ] A2: A viewer posts a comment (201) and cannot delete another user's comment (403).
- [ ] A3: A share-link visitor POSTing a comment gets 403 and sees existing comments.
- [ ] A4: Mentioning a user with no access to the document creates no mention row and sends no email.
- [ ] A5: Ten mentions of the same user in one thread within 10 minutes produce exactly one email.
- [ ] A6: After `purge()` runs on a document deleted 31 days ago, no comment row for it remains and the call does not throw.
- [ ] A7: After `eraseUser(5)`, comments by user 5 show author "Deleted user" and no email address appears in any response.
- [ ] A8: Saving a document that removes a quoted paragraph marks its comment `outdated` and the comment still lists.
- [ ] A9: A document with 2,000 comments returns page 1 (50 items) in under 300 ms p95 in the staging benchmark.

## Open questions
- Should reviewer notes be converted to comments later? (Recommended: yes in v2, one comment per paragraph of the old blob, authored by "Imported".)
