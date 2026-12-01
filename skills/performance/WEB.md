# Web performance

Measure two ways and use both: lab data (Lighthouse, a DevTools performance trace; reproducible, good for finding causes and for CI) and field data (the `web-vitals` library, CrUX, RUM; what users actually get, and the only proof a fix worked). Test on a mid-range phone profile with throttled network and CPU, not your laptop. Judge the 75th percentile.

## Core Web Vitals targets (good, at p75)

| Metric | Good | Poor |
| --- | --- | --- |
| LCP, largest contentful paint | 2.5 s or less | over 4 s |
| INP, interaction to next paint | 200 ms or less | over 500 ms |
| CLS, cumulative layout shift | 0.1 or less | over 0.25 |

Also watch TTFB (aim under about 800 ms) and long tasks (main-thread work over 50 ms).

## Where to look, by symptom

| Symptom | Likely cause | Check |
| --- | --- | --- |
| Slow LCP | Slow server response, render-blocking CSS/JS, the hero image loaded late or too large, client-side rendering before content | Network waterfall; LCP element and its phases in the trace |
| Poor INP | Long tasks on the main thread, heavy handlers, large re-renders, layout thrash | Performance trace: long tasks during the interaction; React profiler commits |
| High CLS | Images or embeds without dimensions, late-injected banners, font swap, content inserted above existing content | Layout shift regions in the trace |
| Big first load | Large JS bundle, many requests, unused code | Bundle analyzer (webpack-bundle-analyzer, source-map-explorer, vite-bundle-visualizer) |

## Bundle and JavaScript

- Analyze before cutting. The biggest module is often a dependency imported for one function (date, lodash, charts, icons) or a locale/data table.
- Split by route and lazy-load rarely used heavy features (editors, charts, maps, modals) with dynamic `import()`. Modern bundlers tree-shake ESM named imports; barrel files and CommonJS packages defeat it.
- Budget the initial JS: under about 170 KB gzipped for the critical path on mobile is a common target; set a size check in CI so it cannot drift.
- Defer third-party scripts (analytics, chat, tags): `async` or `defer`, or load after interaction. They often dominate main-thread time.
- Break up long tasks: yield (`scheduler.yield()`, `setTimeout` chunks), move heavy computation to a Web Worker, and virtualize long lists (keep keyboard and accessibility behavior).
- Memoization (`React.memo`, `useMemo`) only after the profiler shows a costly repeated render; it adds dependency bugs and memory.
- Server-render or statically render content that does not need the client; avoid fetch waterfalls (a request that waits for another component to render before starting). Start independent requests together.

## Images, fonts, CSS

- Declare `width` and `height` (or `aspect-ratio`) on every image and embed: prevents CLS.
- LCP image: do not lazy-load it; give it `fetchpriority="high"` and preload it if discovered late. Lazy-load below-the-fold images with `loading="lazy"`.
- Serve AVIF or WebP with a fallback, responsive `srcset` and `sizes`, and size to the displayed size times device pixel ratio. A 4,000 px photo shown at 400 px is wasted bytes.
- Fonts: self-host, `font-display: swap` (or `optional`), preload the one or two critical files, subset to the needed characters, use WOFF2. Match fallback metrics to limit shift.
- Inline the small critical CSS and load the rest without blocking; remove unused CSS.
- `preconnect` only to origins used on the first screen; too many hints compete.

## Caching and delivery

| Resource | Header |
| --- | --- |
| Hashed static assets (`app.3f2a1c.js`) | `Cache-Control: public, max-age=31536000, immutable` |
| HTML documents | `Cache-Control: no-cache` (revalidate with ETag) or a short max-age with `stale-while-revalidate` |
| API responses, public | `max-age` plus `stale-while-revalidate`; `Vary` on what changes the body |
| Per-user responses | `private` or `no-store`; never cache them on a shared CDN |

- Use a CDN for static assets and cacheable pages; check cache hit ratio, not only that it is configured.
- HTTP/2 or HTTP/3, and brotli for text assets. Avoid redirect chains.
- Service workers can help repeat visits but add invalidation complexity; use them for a reason.

## Verify

Re-run the same trace or Lighthouse (at least 5 runs; scores vary 5 to 10 points), compare LCP/INP/CLS and the specific metric you set out to change, and then confirm in field data after release. A better Lighthouse score from removing needed content or loading state is not a win.
