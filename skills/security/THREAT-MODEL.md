# A lightweight threat model

Use for a new feature that adds a trust boundary, a new class of data, an external integration or a new kind of caller (a public endpoint, an uploaded file, a webhook, an LLM tool, a new tenant model). It is a half page that changes the design before code is written, not a document for its own sake. Skip it for a change that adds no input, data or caller.

## Four questions

1. **What are we building?** Draw the data flow in words: actor, entry point, component, store, external call, output. Mark each place where data crosses a trust boundary: internet to server, user to user, tenant to tenant, server to internal network, app to third party, application to model.
2. **What can go wrong?** Walk each boundary with STRIDE as prompts: **S**poofing identity, **T**ampering with data, **R**epudiation (no audit trail), **I**nformation disclosure, **D**enial of service, **E**levation of privilege. Add abuse by a legitimate user (another tenant, a free-tier user, a malicious insider) and, if a model is involved, an attacker who controls any text the model reads.
3. **What are we doing about it?** One concrete control per threat, with its location (route, handler, query, config), or an explicit decision to accept the risk and who accepts it.
4. **Did it work?** For each control, the test that attacks it. A control with no attack test is an assumption.

## Method

1. **Assets:** what an attacker wants (credentials, personal data, money movement, other tenants' data, integrity of a record, compute budget, the build pipeline).
2. **Actors and capabilities:** anonymous, authenticated user, another tenant, partner, operator, compromised dependency, content the model reads. State what each can already do; do not credit an attacker with access that makes the attack pointless (an admin who can already read the table).
3. **Entry points:** every way data or control gets in. Include the non-HTTP ones: queues, cron and workers, webhooks, file watchers, admin scripts, CI triggers, tool calls.
4. **Abuse cases** in the form *actor does X by Y to reach asset Z*. Keep 5 to 10; more means the list has become a checklist. Prefer cases that map to a boundary over generic categories.
5. **Rank** by likelihood times impact with a one-line reason, adjusted for existing controls. Typical high: pre-auth code execution, auth bypass, cross-tenant access, credential theft, injection that reaches the database or filesystem, SSRF to metadata. Typical medium: partial disclosure, targeted denial of service of a critical component, replay of a non-financial action. Typical low: disclosure of non-sensitive data, issues needing an unlikely precondition.
6. **Controls and tests:** pick the cheapest control that removes the cause (not the symptom), name the place it lives, and write the attack test.
7. **Residual risk and assumptions:** what is left, who knows, and which assumption (internet-exposed? multi-tenant? PII?) most changes the ranking. If the answer is unknown and expensive to guess wrong, ask the user one question; otherwise state the assumption and proceed.

## Output

<threat-model>
**Feature:** one line · **Exposure:** internet / internal / partner · **Data:** classes handled
**Boundaries:** `A -> B` (what crosses, how it is authenticated)
| # | Abuse case (actor, action, asset) | Likelihood / impact | Control (where) | Attack test |
| --- | --- | --- | --- | --- |
**Accepted risk:** each item, owner
**Assumptions:** the ones that change the ranking
</threat-model>

Keep it under a page. Put it in the PR description or beside the code (`docs/threat-model-<feature>.md`) when the user wants it kept; otherwise show it in chat before implementing and carry the attack tests into the code.

## Example, abbreviated

*Feature: users paste an image URL, we return a thumbnail.* Boundary: user input -> server -> arbitrary host.

| # | Abuse case | L / I | Control | Attack test |
| --- | --- | --- | --- | --- |
| 1 | Anonymous user points the fetcher at cloud metadata and reads credentials from the thumbnail error or timing | High / High | Resolve, block internal ranges, pin the address, manual redirects re-checked, generic errors | Metadata, loopback and encoded forms refused with no request made |
| 2 | User submits a 5 GB URL to exhaust memory | Medium / Medium | Streamed size cap, timeout, per-user rate limit | Oversized body aborts at the cap |
| 3 | Crafted image exploits the decoder | Low / High | Decode in a worker with memory and time limits, maintained library | Malformed file returns 422 and the worker survives |

Accepted: DNS rebinding between check and connect if the HTTP client cannot pin the address; egress firewall owner is platform team.

## Calibration

- A threat needs a path from something an attacker controls to an asset. "Could be abused in theory" with no path is not a row.
- Separate runtime exposure from CI, build and test tooling, and from examples.
- Evidence beats assumption: cite the route, query or config the claim rests on; mark guesses as assumptions.
- Prefer removing the capability (do not fetch arbitrary URLs, do not store the field) over adding a control around it.
