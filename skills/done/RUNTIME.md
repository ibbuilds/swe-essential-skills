# Verifying a change in the running product

Run the product the way its user meets it: the CLI at its command, the service at its port, the terminal program at its prompt, the desktop app at its window, the library at its public import, the page in a browser. A test that calls an internal function skips the layer users actually hit: argument parsing, wiring, encoding, startup config, file output. Those layers are where "tests pass, feature broken" bugs live.

## Recipe first

If the repo has `.claude/skills/verify/SKILL.md`, a `run-*` project skill, or a documented smoke, e2e or qualification script, use it as written. It holds launch details someone already found the hard way. When it fails for a reason unrelated to your change, say so, fix the recipe and keep the fix.

## Pick the interface for the surface

| Surface | Drive it with | Look at |
| --- | --- | --- |
| CLI | The real entry (`bin/`, package `bin`, `cargo run --`, `python -m`) with arguments typed as the docs show them, both option forms where the parser accepts both | Exit code, stdout and stderr, every file written, read back |
| Service or API | The real server process on its own port, then HTTP or socket requests | Status, headers, body, and the persisted effect (a second request, the database row, the file) |
| Interactive terminal | Its stdin, line by line, or a PTY when it checks for a terminal | The prompt and output after each input, a clean exit |
| Desktop app | The repo's own UI test harness; for WebView2, Electron or CEF apps the web content through the remote debugging port; otherwise UI Automation (`inspect`, `invoke`, `set-value`, `wait-for`) | The changed control's state, then a screenshot you actually look at |
| Library or SDK | A scratch script that imports the package the way a consumer does (built output or package name, not `src/` internals) | Return values and errors at that boundary |
| Web page | The page in a browser; steps below | Screen, console, network |
| Feature that calls a model | Its tool and prompt contracts with recorded or fixed responses; live model runs only when the user approves the cost | Parsed output against the expected shape and values |

Expected results come from the request, the docs or the previous behavior, worked out before you look at the output. Use input the author did not test: the documented example, the other option spelling, an empty file, non-ASCII text, a value read from text rather than typed as a number.

## Rules that apply to every surface

- **Which build.** Name the commit or artifact you checked. Rebuild or restart after the last edit; a running server, an installed binary or a cached bundle can be older than the code.
- **Own your instance.** Use a free port, a temporary data directory, a scratch profile and test accounts. Never point a check at production data, the user's logged-in browser profile or real customers. If two copies cannot run side by side, do not drive one the user is using.
- **Ready means usable.** Wait for a ready line or a successful request with a timeout, not a fixed sleep. A process that is up but still migrating is not ready.
- **Input on Windows desktops.** Clicks, typing and drags need an unlocked desktop with the target window in front. UI Automation patterns and the remote debugging port do not. A locked or headless session blocks only the input path.
- **Stop what you started.** Record each PID and stop it by PID (`kill $!`, `Stop-Process -Id`), then check the port is free. Never stop by name: `taskkill /IM node.exe` ends every Node program on the machine. Delete scratch data; keep the evidence.
- **Blocked is a result.** When a prerequisite is missing (a device, an external program, credentials, an interactive desktop), stop and report "blocked: <what is missing>" with the exact steps for the person who has it. Do not substitute a mock and call the product tested.
- **Keep what you found.** A defect seen only in the running product gets a regression test at the lowest level that can fail for it (the parser, the wiring, the file writer), shown red before the fix.

## Web pages

1. **Find the page.** From the router, the dev-server config and the package scripts, work out the exact URL (port and route) and the actions that reach the changed state.
2. **Run it.** If the session has the `run` skill, call the Skill tool with `run`. Otherwise start the dev server in the background, note its PID, and use whichever browser tool the session has: the built-in browser, chrome-devtools, Claude in Chrome, or Playwright.
3. **Exercise the change.** Perform the user's action and capture the changed state: the text, the disabled state, the layout. Check the states around it: loading, error, empty, and a narrow viewport when layout changed.
4. **Read console and network** during the flow. Each error is fixed or explained; each request the flow fires has its method, path and status.

<runtime-evidence>
**Build:** <commit or artifact, rebuilt or restarted after the last edit>
**Interface:** <command, URL, port, window or import used>
**Steps and observed result:** <input → output, quoted>
**Side effects:** <files, rows, requests checked> | none expected
**Cleanup:** <PIDs stopped, port free, scratch removed>
**Not verified / blocked:** <what is missing and the steps for whoever has it> | nothing
</runtime-evidence>
