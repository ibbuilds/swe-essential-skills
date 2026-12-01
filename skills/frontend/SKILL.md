---
name: frontend
description: 'UI engineering that survives real users and a real browser. Use when building or changing a component, page, form, search box, list, dialog or client-side data flow, or asked about accessibility, a11y, WCAG, loading or error states, stale or wrong data on screen, LCP, INP, CLS, bundle size, hydration or re-renders, even when the change looks like markup or a screenshot seems enough. For slow servers, queries, jobs or builds use performance; for a bug that began with a merge use diagnose.'
metadata:
  type: technique
---

**Frontend work** is done when the changed journey works under adverse timing, with a keyboard and a screen reader's view of the page, and has been observed in a real browser, not when the happy path renders.

## Method

1. **Model the states first.** One status per data view, not stacked booleans: loading (first), refreshing (keep the data on screen), empty, partial, error with a retry that keeps entered input, denied. No data is not "loading" and not "empty". Done when each state has a visible rendering.
2. **Give every action an owner for its async result.** Read [ASYNC-STATE.md](ASYNC-STATE.md) before writing a fetch, mutation or optimistic update. The rules that decide correctness:
   - A response may only update the screen if its input is still current: abort the superseded request, ignore late results by request identity, and treat clearing the field as a new input. Debounce lowers request volume, not staleness.
   - Optimistic edits are a list of pending edits per item. A failure removes only its own edit. Restoring a whole-state snapshot erases later edits and other items.
   - A disabled button is not a double-submit guard. Guard in the handler and send an idempotency key; after a timeout the outcome is unknown, not failed.
   - Error boundaries only catch render errors. Event-handler and async errors need an explicit route into state.
3. **Build with native semantics.** Read [ACCESSIBILITY.md](ACCESSIBILITY.md) for forms, dialogs, focus, live regions and WCAG 2.2 AA specifics. Lighthouse 100 is not conformance: automation finds a minority of issues, so also do a keyboard-only pass.
4. **Measure performance, never guess.** Read [WEB-PERF.md](WEB-PERF.md) for LCP, INP, CLS and bundle budgets. Without a trace or field data, say a metric is likely at risk, not failing.
5. **React or Next.js:** read [REACT.md](REACT.md). Order of impact: request waterfalls, bundle size, RSC payload size, client fetching, and last re-renders.
6. **Observe it in a browser.** Read [BROWSER.md](BROWSER.md) to drive the journey, force the adverse cases and read console and network. Done when the report below is filled, with `not verified: <why>` for anything unobserved.

## Judgment calls

- Prefer the platform: `<button>`, `<dialog>`, `<label>`, `<form>`, native validation, CSS, before a library or ARIA.
- Server state belongs in the project's query layer or framework loader, not copied into component state by effects. Shareable state belongs in the URL.
- Keep visual design as found. Fix a real usability or accessibility defect and report it, don't restyle.
- Client validation helps users; the server stays authoritative.
- Effects synchronize with external systems. Derive values during render and put interaction logic in handlers.

<frontend-report>
**Journey:** <URL and actions> · **States seen:** loading / empty / error / refreshing
**Async cases forced:** <out-of-order, failure, double submit, offline> → <result>
**Keyboard and focus:** <path taken, where focus lands> · **Axe or Lighthouse:** <findings> (not proof of conformance)
**Console / network:** <errors, requests with status> · **Metrics:** <LCP/INP/CLS with conditions> | not measured
**Not verified:** <what and why>
</frontend-report>
