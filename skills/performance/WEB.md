# Web performance

Measured, not guessed. Without runtime evidence write "likely cause" and leave the metric untouched.

## Core Web Vitals targets (75th percentile of real visits)

| Metric | Good | Poor | Measures |
| --- | --- | --- | --- |
| LCP, largest contentful paint | 2.5 s or less | over 4 s | when the largest visible element paints |
| INP, interaction to next paint | 200 ms or less | over 500 ms | worst interaction latency across the visit |
| CLS, cumulative layout shift | 0.1 or less | over 0.25 | unexpected layout movement |

Also watch TTFB (under about 800 ms leaves LCP headroom) and long tasks (main-thread work over 50 ms).

## Measure in this order

1. **Field data** says whether users have a problem: CrUX for the page or origin (28-day window), or your own RUM with the `web-vitals` library. Lab results never replace it.
2. **Lab trace** says why. A DevTools performance trace (with Chrome DevTools MCP: `performance_start_trace`, then `performance_analyze_insight` for the failing metric only), throttled like a mid-range phone (CPU 4x, Slow 4G), not your laptop. Repeat at least 3 times and report the median; single runs vary 5 to 10 points.
3. **Change one thing, re-measure the same way.** A field metric needs new visits, so after a fix report the lab number and say the field number will move later.
4. Lighthouse performance runs are lab runs that cannot observe INP. DevTools MCP's `lighthouse_audit` excludes performance, so use a trace.

## Where to look, by symptom

| Symptom | Likely cause | Check |
| --- | --- | --- |
| Slow LCP | Slow server response, render-blocking CSS/JS, hero image discovered late or too large, client rendering before content | Network waterfall; LCP element and its phases in the trace |
| Poor INP | Long tasks, heavy handlers, large re-renders, layout thrash, third-party scripts | Long tasks during the interaction; React profiler commits |
| High CLS | Media without dimensions, late banners, font swap, content inserted above what is shown | Layout shift regions in the trace |
| Big first load | Large JS bundle, many requests, unused code | Bundle analyzer (webpack-bundle-analyzer, source-map-explorer, vite-bundle-visualizer) |

## LCP

Break it into four parts and fix the largest first: TTFB, resource load delay (discovered late), resource load duration (too many bytes), element render delay (blocked by JS or CSS). Load delay and render delay should each be a small share.

- The LCP image must be in the initial HTML as an `<img>`, not a CSS background or JS-inserted. Give it `fetchpriority="high"`; never `loading="lazy"`. Add `<link rel="preload" as="image">` only if the trace shows late discovery.
- Content that waits for client JS and then a fetch (`useEffect` fetch) cannot be fast. Render it on the server or at build time, and start independent requests together instead of in a waterfall.
- Remove render-blocking CSS and sync scripts in `<head>`: `defer` or `async` scripts, inline the small critical CSS.

## INP

Split into input delay (main thread busy), processing (handlers) and presentation (layout and paint after).

- Long tasks over 50 ms block input. Yield (`scheduler.yield()` where available, else `setTimeout(0)` chunks) or move computation to a Web Worker. In React use `startTransition` or `useDeferredValue` for non-urgent updates such as filtering while typing.
- Keep handlers small: visual update first, analytics and storage writes after.
- Large DOMs slow every interaction (Lighthouse warns near 800 nodes, flags past 1,400). Virtualize long lists, keeping keyboard and accessibility behavior, or use `content-visibility: auto` with `contain-intrinsic-size`.
- Third-party scripts (tags, chat widgets, A/B tools) often dominate main-thread time: trace them, defer them, load after interaction or drop them.
- Don't read layout (`offsetHeight`) between writes in a loop.
- Memoize (`React.memo`, `useMemo`) only after the profiler shows a costly repeated render; it adds dependency bugs and memory.

## CLS

- Give every `img`, `video` and `iframe` `width` and `height` or an `aspect-ratio`.
- Reserve space for late content (ads, banners, consent bars, skeletons with final dimensions). Never insert above shown content except in response to a user action.
- Fonts: self-host WOFF2, `font-display: swap` or `optional`, preload only the one or two critical files, subset, and match fallback metrics (`size-adjust`). `next/font` does this.
- Animate `transform` and `opacity`, not `top`, `height` or `margin`.
- An unload handler blocks the back/forward cache; use `pagehide`.

## Bundle

- Analyze before cutting. Typical culprits: a date, charting or icon library imported whole or through a barrel file, `import _ from 'lodash'`, two versions of one dependency, a locale or data table, polyfills for browsers you don't support, an editor package on every page.
- Budget per route from a measured target and check it in CI (`size-limit`, bundler stats, the framework's route size table). Under about 170 to 200 KB of compressed JavaScript for the first route on mobile is a common starting point; tighten from field data.
- Split by route and interaction: dynamic `import()` for modals, editors, charts, maps and anything below the fold; preload on hover or focus of the trigger so it still feels instant.
- Tree shaking needs ESM named imports and `sideEffects: false`; barrel files and CommonJS packages defeat it.
- Images and fonts count too: judge total transfer, not only JS.

## Images and delivery

- Serve AVIF or WebP with `srcset` and `sizes`, sized to the displayed size times device pixel ratio; lazy-load below-the-fold images.
- `preconnect` only to origins used on the first screen; too many hints compete.

| Resource | Header |
| --- | --- |
| Hashed static assets (`app.3f2a1c.js`) | `Cache-Control: public, max-age=31536000, immutable` |
| HTML documents | `no-cache` (revalidate with ETag) or a short max-age with `stale-while-revalidate` |
| Public API responses | `max-age` plus `stale-while-revalidate`; `Vary` on what changes the body |
| Per-user responses | `private` or `no-store`; never on a shared CDN |

- CDN for static assets and cacheable pages; check the hit ratio, not only that it is configured. HTTP/2 or 3, Brotli for text, no redirect chains.
- Service workers help repeat visits but add invalidation complexity; use them for a reason.

## Report

State the page, device and network emulation, the number of runs, and before and after medians. Name the LCP element, the long task or the shifting node that explained it. A better score from removing needed content or a loading state is not a win; never report "improved" without a number.
