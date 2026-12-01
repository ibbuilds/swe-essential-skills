---
name: tickets
description: 'Tracer-bullet tickets from a spec or plan, written to TICKETS.md. Use when the user says "break this into tickets", "split into issues", "turn this into a backlog", "what are the pieces of work", "hand this out to the team", or gives a SPEC.md to plan, even when the work splits naturally by layer or person (database, API, UI) or has chore-like items (migration, audit). For the spec use spec; for whole-project planning use pm-essential-skills:plan-first.'
metadata:
  type: technique
---

**Tickets** here are tracer bullets: each crosses every layer it needs (data, server, UI, jobs) and delivers behavior someone can try. Ticket 1 is the thinnest working path through all layers; later tickets widen it. A backlog sliced by layer integrates last, so every integration error arrives at the end.

## Method

1. **Read the spec and the code.** Note the layers each acceptance item touches and the modules it extends. If items lack IDs, number them A1... in spec order and say so.
2. **Cut the tracer.** Take the most important user path in its simplest form across every layer: hard-code, skip validation and polish. It proves wiring, deploy and the riskiest assumption. Done when ticket 1 alone gives a user something to try.
3. **Widen by behavior.** One ticket per acceptance item or small group (at most three), each still crossing the layers it needs. Split by behavior (variant, rule, workflow step, data case), never by component. Read [SLICING.md](SLICING.md) for the patterns and the few legitimate single-layer tickets. Done when no title needs "and".
4. **Assign every item once.** Each acceptance item belongs to exactly one ticket, cited by ID on a `Covers:` line. Security, privacy and performance items go in the slice where they first become checkable. A property needed at the first write (encryption at rest, an authorization check) rides in the ticket that first writes the data, never in a later "hardening" ticket. Done when the closing coverage list names every ID once.
5. **Order by what blocks what.** A blocker is something a ticket cannot be built or verified without: a route it calls, a column it reads. Check the orderings that bite: backfill before the constraint that needs it, the check before the counter of its failures, every consumer moved before the old form is removed. Do not chain tickets that merely feel sequential. Done when there is no cycle and, after ticket 1, at least two tickets can start in parallel where the spec allows.
6. **Mark who can do it.** AFK when an agent can finish from the ticket alone. HITL when a human must act: provision a key, answer a spec Open question (name it), review a design, touch production data. When only part of a ticket waits on a decision, slice so the rest ships.
7. **Write `TICKETS.md`**, or the file the user names. Create GitHub issues only when asked, in dependency order, with blockers as issue links.

Name modules, not line numbers. A ticket fits one working session; if its acceptance needs more than three lines, split it.

<ticket-template>
## <N>. <user-visible outcome>
**Blocked by:** <N, N> or none · **Mode:** AFK | HITL: <what the human does>
**Covers:** <A1, A4>
**Layers:** <for example schema, route, page>
**Build:** <two to four sentences of behavior>
**Acceptance:**
- [ ] <A1: checkable result, copied from the spec>
**Out of scope:** <the nearby thing this does not do>
</ticket-template>

End the file with `## Coverage`: `A1: 1, A2: 3, ...`.
