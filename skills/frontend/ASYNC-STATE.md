# Async state correctness

Pick the concurrency policy from what the action means, then test it with promises you resolve by hand.

| Action | Policy | Why |
| --- | --- | --- |
| Search, filter, autocomplete, route data | Latest wins: abort the old, ignore stale | Only the current input matters |
| Submit, pay, create, send | Exhaust: ignore repeats while one is in flight, plus an idempotency key | A repeat creates a second record |
| Edits to one item (rename, toggle) | Per-item pending list, newest shown | Each save can fail on its own |
| Edits to different items | Independent | One failure must not touch another item |

## Latest wins

- Give each input a generation number (or key the result by the full query: text, filters, account, page). Commit a result only when its generation is still current. This holds even with abort, because completion and cancellation race.
- `AbortController`: pass `signal` to `fetch`. An aborted fetch rejects with `AbortError`. That is not a failure, so never render it as an error. Abort also covers a blank or cleared input, and component unmount.
- Abort stops the browser waiting, not the server working. Never use it to undo a write.
- An old request failing after a newer success must not show an error.
- In React, a hand-written `useEffect` fetch needs a cleanup that aborts or sets an `ignore` flag. A keyed query library (TanStack Query, SWR, the framework loader) does this for you, so prefer it.
- Keep previous results on screen while the next query loads (`refreshing`) unless they would mislead. Show a loading spinner only after about 200 ms to avoid a flash.
- Test it with a harness whose fetch returns promises you resolve by hand: resolve newest first, oldest first, fail the old one after the new one succeeds, clear the box mid-request. Sleeping in tests proves nothing.

## Optimistic updates

Rules that survive overlapping edits:

1. Per item, store `confirmed` (last value the server accepted) and a list of pending edits, each with an increasing sequence number.
2. Show the newest pending edit with a sequence above the confirmed one, else `confirmed`.
3. Success: set `confirmed` only if this edit's sequence is newer than the current confirmed sequence. An older response arriving late must not win. Remove the edit from the list.
4. Failure: remove only this edit and surface the error. Never restore a snapshot taken earlier, because it erases later edits and edits to other items.
5. Cases that must be tested: A fails then B succeeds (B stays), B fails while A pending (shows A), both fail (original), B succeeds then A succeeds or fails (B stays), failure on one item while another item has a pending edit.

With a query library, cancel in-flight refetches of that key when the mutation starts, and on settle refetch rather than restoring a snapshot. Skip the refetch while other mutations on the same key are still in flight, or it overwrites their optimistic state. Check current docs for the installed version.

Do not use optimistic UI for payments, deletes that cascade or hardware commands. Show pending, then confirmed.

## Double submit and unknown outcomes

- A disabled button is a UX hint. Enter key repeats, double clicks before re-render, a second tab, a retry from the network layer, and another caller of the same handler all bypass it. Guard in the handler (`if (inFlight) return`, or share the one promise).
- Generate the idempotency key once per user intent (when the form opens or the intent is created) and reuse it on every retry of that intent. Edited data is a new intent and gets a new key. The server must honor it, so name that dependency if it does not.
- On timeout or lost connection the write may have committed. Show "could not confirm", not "failed". Reconcile by refetching or by retrying with the same key before offering a fresh submit.
- Keep entered values on a recoverable error. Clear the pending state in `finally`.

## Error ownership

- A React error boundary catches errors while rendering, in lifecycle methods and constructors below it. It does not catch event handlers, timers, promises, server rendering, or errors thrown in the boundary itself.
- Route each failure to the owner that can show it: catch in the handler and set error state, use the query library's `error`, or rethrow into render (`setState(() => { throw err; })`) when a boundary should own it.
- Framework error files (Next.js `error.tsx`) have the same limits. In Server Actions, return expected failures (validation, conflicts) as values, for example through `useActionState`, and let only unexpected ones throw.
- `unhandledrejection` and `window.onerror` are telemetry, not user feedback.
- Every error state needs wording, a retry, and a way to keep the user's work.

## Lifecycle and state ownership

- Remove listeners, timers, observers and subscriptions in cleanup. React StrictMode runs effects twice in development to expose missing cleanup, so fix it rather than disabling StrictMode.
- Derive, don't sync: a value computable from props, state or the URL is computed during render. Storing a second copy makes impossible combinations.
- Use a reducer or state machine when booleans can contradict each other (`loading` and `error` both true).
- Key caches by everything that changes the answer, and clear private data on account switch.
- Offline queued writes need ordering, deduplication, conflict handling and visible status.

## Text input

Enter that confirms an IME candidate must not submit. Check `event.isComposing` (and `keyCode 229` for older Safari) before treating Enter as send. Do not rewrite the value of a controlled input mid-composition.
