---
name: spec
description: 'Technical spec grounded in the code, written to SPEC.md. Use when the user says "spec", "PRD", "requirements", "let''s pin down what we''re building", "write up what we need for X", or describes a feature with open decisions before code exists, even when they are away and want a draft, or the idea seems clear enough to start coding. For work breakdown use tickets; for discovery or stress-testing a plan use pm-essential-skills:plan-first.'
metadata:
  type: collaborative
---

A **spec** is the decisions that change the build, plus acceptance an implementer can check without asking anyone. A feature description is not a spec. Decide in order of cost to reverse: permissions, data model and lifecycle, existing data and clients, concurrency, then UI detail.

## Method

1. **Read the code, then find every consumer.** Read what the feature touches, the README and comments that carry numbers (volumes, windows, limits), and existing constraints (CHECK, UNIQUE, foreign keys). Then grep every consumer of whatever you add or change: a new status value, column, role or event reaches jobs, webhooks, serializers and old API clients, reports, emails, access gates, exports and admin tools. Done when each consumer is in Decisions or Open questions.
2. **Surface the decisions.** Walk [DECISIONS.md](DECISIONS.md) for the ones this feature raises: ownership and permissions, lifecycle (delete, restore, erase), existing data, concurrency, time, failure behavior, non-functional targets. Done when none that applies is unmentioned.
3. **Decide or ask, depending on who is there.** If the user is present and a choice is expensive to reverse, ask: one round, at most four questions, each with your recommended answer and what it changes. If they are away, said "draft it", or the run is non-interactive, never stop at questions: record cheap-to-reverse choices as decided defaults, and list the rest under Open questions with a recommendation and what is blocked until answered. Facts come from the repo, never from the user.
4. **Pin terms.** One name per concept, with the code identifier. When code and users disagree ("workspace" vs `org`), pick one and record it. Name every state and event the same way everywhere in the spec.
5. **Write acceptance as checks.** Read [ACCEPTANCE.md](ACCEPTANCE.md). Each item is numbered (A1...) and states a starting state, an action and an observable result with concrete values. Cover failure, concurrency, existing-data and numeric-target cases, not only the happy path.
6. **Fresh-eyes check.** Give only SPEC.md to a subagent (or reread it yourself as one) acting as the implementer who cannot ask questions. List each place a guess would change what gets built. Answer from the repo, or add it to Open questions. Done when the list is empty.

Keep it as short as the decisions allow. A 400-word spec that settles twelve things beats 2,000 words of prose that settles four. State what the repo shows as fact, not as a decision.

<spec-template>
# <Feature>

## Problem
<who hurts today, how, in numbers if known>

## Terms
- **<term>**: <one meaning>. Code: `<identifier>`.

## Decisions
- <decision>: <what we do>, because <reason>. (Default | Confirmed)

## Non-goals
- <what a reader might assume is included but is not>

## Acceptance
- [ ] A1: Given <state>, when <action>, then <observable result with values>.

## Open questions
- <question>. Recommended: <answer>. Blocks: <what cannot be built until answered>.
</spec-template>
