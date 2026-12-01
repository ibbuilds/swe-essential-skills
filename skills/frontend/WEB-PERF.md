# Core Web Vitals and bundle budgets

Measured, not guessed. Without runtime evidence write "likely cause" and leave the metric untouched.

## Targets (75th percentile of real visits)

| Metric | Good | Poor | Measures |
| --- | --- | --- | --- |
| LCP | at most 2.5 s | over 4 s | when the largest visible element paints |
| INP | at most 200 ms | over 500 ms | worst interaction latency across the visit |
| CLS | at most 0.1 | over 0.25 | unexpected layout movement |

TTFB under about 0.8 s is the usual guide for LCP headroom.

## Measure in this order

1. **Field data** says whether users have a problem: CrUX for the page or origin (28-day window), or your own RUM using the `web-vitals` library. Lab results never replace it.
2. **Lab trace** says why. Use Chrome DevTools MCP `performance_start_trace`, then `performance_analyze_insight` for the failing metric only. Throttle like a mid-range phone: `emulate` with CPU 4x and Slow 4G. Repeat at least 3 times and report the median, since single runs vary.
3. **Change one thing, re-measure the same way.** A field metric needs new visits, so after a fix report the lab number and say the field number will move later.
4. Lighthouse performance runs are lab runs that cannot observe INP. DevTools MCP's `lighthouse_audit` excludes performance, so use a trace for performance.

## LCP

Break it into four parts and fix the largest first: TTFB, resource load delay (discovered late), resource load duration (too many bytes), element render delay (blocked by JS or CSS). Load delay and render delay should each be a small share.

- The LCP image must be in the initial HTML as an `<img>`, not a CSS background or JS-inserted. Give it `fetchpriority="high"`. Never `loading="lazy"` on it. Add `<link rel="preload" as="image">` only if the trace shows late discovery.
- Serve the right size (`srcset`, `sizes`) in AVIF or WebP.
- Content that waits for client JS then a fetch (`useEffect` fetch) cannot be fast. Render it on the server or at build time.
- Remove render-blocking CSS and sync scripts in `<head>`. Use `defer` or `async` for scripts.

## INP

Split into input delay (main thread busy), processing (handlers), presentation (layout and paint after).

- Long tasks over 50 ms block input. Break the work up: `scheduler.yield()` where available, else `setTimeout(0)`. In React use `startTransition` or `useDeferredValue` for non-urgent updates such as filtering a list while typing.
- Keep handlers small. Do the visual update first and defer analytics and storage writes.
- Large DOMs slow every interaction. Lighthouse warns near 800 nodes and flags past 1,400. Virtualize long lists, or use `content-visibility: auto` with `contain-intrinsic-size`.
- Third-party scripts (tags, chat widgets, A/B tools) are a common cause: trace them, defer them or drop them.
- Avoid reading layout (`offsetHeight`) between writes in a loop.

## CLS

- Give every `img`, `video` and `iframe` `width` and `height` or an `aspect-ratio`.
- Reserve space for late content: ads, banners, consent bars, skeletons with the final dimensions. Never insert above content already shown, except in response to a user action.
- Fonts: `font-display: swap` or `optional`, preload only the critical woff2, and match fallback metrics (`size-adjust`). `next/font` does this.
- Animate `transform` and `opacity`, not `top`, `height` or `margin`.
- An unload handler blocks the back/forward cache. Use `pagehide`.

## Bundle budgets

- Set a budget per route from a measured target, and check it in CI (`size-limit`, bundler stats, or the framework's route size table). A common starting point is under about 200 KB of compressed JavaScript for the first route. Treat it as a heuristic, then tighten from your field data.
- Find the cost with the bundler's analyzer. Typical culprits: a date or charting library imported whole, `import _ from 'lodash'`, an icon library through a barrel file, two versions of one dependency, polyfills for browsers you don't support, a markdown or editor package on every page.
- Split by interaction: dynamic `import()` for modals, editors, charts and anything below the fold. Preload on hover or focus of the trigger so it still feels instant.
- Tree shaking needs ESM and `sideEffects: false` in the package. Import from the module path, not a barrel (see REACT.md).
- Images and fonts count too: total transfer for the page, not only JS.
- Cache hashed assets for a year with `immutable`, keep HTML short-lived, and send Brotli.

## Reporting

State the page, device and network emulation, the number of runs, and before and after medians. Name the LCP element, the long task or the shifting node that explained it. Do not report "improved" without a number.
