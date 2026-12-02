# Verifying a UI change in a real browser

Evidence is what you observed in the running app: a screenshot, a snapshot, console and network. Unit tests and a green build are not evidence for visibility, focus or layout.

## Steps

1. **Find the page.** From the router, dev-server config and package scripts, work out the URL (port and route) and the actions that reach the changed state. Done when you can name the URL and each action.
2. **Run it.** If the session has the `run` skill, call the Skill tool with `run`. Otherwise start the dev server in the background and stop it afterwards by its PID, never by process name. Done when the page loads from the current code, not a stale server or old build. For performance numbers use a production build, since a dev server (and React StrictMode) distorts both timing and request counts.
3. **Pick the browser tool the session has:** the built-in browser, Chrome DevTools MCP, Claude in Chrome, or Playwright. With Chrome DevTools MCP:
   - `navigate_page`, then `take_snapshot` for the accessibility tree with uids. Prefer it over a screenshot to check roles, names and structure. Use `take_screenshot` for layout.
   - `click`, `fill`, `type_text`, `press_key` for the journey. Use `press_key` with Tab and Enter for the keyboard pass.
   - `list_console_messages` and `list_network_requests` (then `get_network_request` for one).
   - `emulate`: viewport `320x640x2,mobile,touch`, `networkConditions` (including Offline), `cpuThrottlingRate`, `colorScheme`, `prefersReducedMotion`, `forcedColors`. Each call replaces all settings, so pass them together.
   - `lighthouse_audit` for accessibility, SEO and best practices (not performance). `performance_start_trace` and `performance_analyze_insight` for LCP, INP, CLS.
4. **Exercise the change.** Do the user's action and capture the result. Then force the adverse cases that apply:
   - Loading: Slow 3G or CPU throttle. Error: Offline, or block the request. Empty: an input with no matches.
   - Races: slow one response so a later one returns first (throttle between actions, or a mocked slow route), then check the screen matches the latest input.
   - Double submit: press Enter twice or click twice quickly and count the POSTs in the network list.
   - Keyboard: Tab through the flow. Focus must be visible, the order must match the visual order, and focus must land sensibly after open, close and submit.
   - Narrow viewport at 320 px, and dark mode when the change touches colour.
5. **Read console and network** during the flow. Done when each error or warning is fixed or explained (hydration warnings, React key warnings, failed requests, CORS), and each request the flow fires has its method, path and status. Duplicate requests in dev are often StrictMode, so confirm in a production build before acting.

If no browser tool is available, say which behaviors are unobserved. Don't dispatch synthetic events or force clicks to get a pass: use real input paths when claiming a user can reach a control.

<ui-evidence>
**URL:** http://localhost:<port>/<route>
**Flow:** <actions performed> · **Forced cases:** <slow, offline, double submit, keyboard, 320 px>
**Screen / a11y tree:** <what it shows> | not verified: <why>
**Console:** clean | <errors> | not verified: <why>
**Network:** <METHOD /path -> status> | not verified: <why>
</ui-evidence>
