# React and Next.js

Check the installed versions in the lockfile and the official docs before relying on a rule. Caching defaults, the React Compiler and `use cache` differ by version. Order by impact, and measure before micro-optimizing.

## 1. Waterfalls (biggest win)

- Independent awaits run in parallel: `Promise.all`, or start the promises first and await later. Sequential `await a(); await b();` doubles latency.
- A child component that fetches after its parent finished fetching is a waterfall. Hoist the fetch to the parent, or start it in parallel and pass the promise.
- Put `Suspense` boundaries around slow pieces so the shell streams, rather than blocking the whole page on the slowest query.
- Await only where the value is used. Check cheap synchronous conditions before awaiting a flag or a remote value.
- Wrap per-request data helpers in `React.cache` so repeated calls in one render tree share one fetch.
- Use `after()` (Next.js) for logging and analytics that must not delay the response.
- Verify in the network panel: requests that start only after another finishes are the waterfall.

## 2. Bundle

- Barrel files (`index.ts` re-exporting hundreds of modules, and icon or component libraries) make bundlers parse thousands of modules, costing hundreds of ms in cold start and slower builds. Import from the specific path, or use Next's `optimizePackageImports` for the library.
- Heavy components used on interaction or below the fold go behind `next/dynamic` or `React.lazy`. `ssr: false` is only allowed in a Client Component.
- Load analytics, chat and tag scripts after hydration (`next/script` `strategy="lazyOnload"` or `afterInteractive`).
- Keep `'use client'` boundaries low in the tree. Everything imported by a client file ships to the browser.

## 3. Server and RSC boundary

- Props passed from a Server Component to a Client Component are serialized into the HTML and the RSC payload. Pass the 3 fields used, not the 50-field record. This is also a leak guard: anything in props is readable in page source, including hidden fields, internal ids and PII.
- The same object passed in two props is serialized twice. Pass it once.
- Don't keep mutable request data in module scope on the server, since it is shared between concurrent requests and leaks between users.
- Server Actions are public HTTP endpoints. Check authentication and authorization inside every one, and validate their input.
- Next.js file conventions: `loading.tsx` for the Suspense fallback, `error.tsx` (a Client Component, catching render errors only), `not-found.tsx`.
- Use `next/image` with explicit size (and `priority` for the LCP image) and `next/font` to avoid layout shift.

## 4. Client data

- Use a keyed cache (TanStack Query, SWR, RTK Query) over `useEffect` plus `fetch`. It deduplicates, cancels and handles ordering. A raw effect needs cleanup. See ASYNC-STATE.md.
- Fetch inside a Server Component, not an effect, when the data doesn't depend on client interaction.
- Version and trim anything in `localStorage`. Reads are synchronous.

## 5. Hydration

- A mismatch between server and first client render comes from `Date.now()`, `Math.random()`, `window`, locale or timezone formatting, or `typeof window` branches. Render the stable value first and update in an effect, use `useSyncExternalStore` with `getServerSnapshot`, or for a single known text node use `suppressHydrationWarning`.
- Delaying all rendering until mount hides the bug and costs LCP. Fix the specific value.
- A theme flash is fixed by a tiny inline script that sets the attribute before paint.

## 6. Re-renders (last, and only with evidence)

- Measure first with React DevTools Profiler or the "Highlight updates" overlay. If the React Compiler is enabled, hand-written `memo`, `useMemo` and `useCallback` are mostly redundant.
- Typical real causes, in order: state held too high in the tree, a new context value object each render, a component defined inside another component (it remounts every render and loses state), index keys on reorderable lists, rendering thousands of rows without virtualization.
- Error boundaries only catch render errors. Event-handler and async errors need an explicit route into state.
- Derive values in render rather than `useEffect` plus `setState`. Reset state with a `key`. Put interaction logic in the handler, not an effect watching state.
- Use `startTransition` or `useDeferredValue` to keep typing responsive while a heavy list updates. Functional `setState` keeps callbacks stable. Pass a function to `useState` for expensive initial values.
- `{count && <X/>}` renders `0`. Use a ternary or a boolean.
- Keep effect dependencies primitive. A new object or array each render re-fires the effect.
