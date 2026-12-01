# Levels, doubles, fixtures and speed

## Choose the level

Use the lowest level that can fail for the real cause. A test that cannot fail for the bug you fear is the wrong level.

| Level | Use it for | Do not use it for |
| --- | --- | --- |
| Unit | Pure logic, calculations, state transitions, parsing, validation, edge cases | Anything where the mocked part is the risk (SQL, serialization, framework wiring) |
| Integration | Code with the real database, queue, file system, HTTP server or framework: queries, transactions, constraints, migrations, auth middleware, serialization | Permutations of business rules; test those at unit level |
| Contract | Two services or a client and a server agree on a schema, status codes, error shapes, field meaning | Business behavior behind the API |
| End to end | A handful of critical journeys across real boundaries (sign up, pay, export), plus their failure and recovery | Every permutation; they are slow and break for unrelated reasons |

A rough proportion for a typical service is mostly unit, a solid layer of integration tests around data and API edges, and a few end-to-end journeys. Adjust to where the bugs actually occur: if the defects are in SQL and wiring, the integration layer is the main layer.

**Test sizes** (Google's way to talk about cost): small tests run in one process with no blocking I/O or sleeps and finish in milliseconds; medium tests use one machine, with a database or local server; large tests span machines or real services. Keep small tests the majority, and tag the larger ones so they can run separately.

**Contract tests.** A consumer states the requests it makes and the responses it needs; the provider runs those against its real implementation (Pact, or schema-based tools such as OpenAPI validators). A schema check alone misses semantic changes (a field that now means something else), so add examples of meaning. A mock generated from the same wrong schema as the implementation proves nothing.

## Test doubles

Double only what crosses a process boundary or is not controllable: network calls, paid APIs, the clock, randomness, email and SMS, the file system when slow.

- Do not double your own modules, internal collaborators or the unit under test. A test that asserts on its mocks tests the mocks.
- Prefer a fake (an in-memory implementation with real behavior) or the real thing (SQLite or a containerized Postgres, a local HTTP server) to a mock with canned answers. Run integration tests against the same database engine as production when SQL dialect differences matter.
- Build doubles from the full real shape: every field the real response has, and its error forms. A partial mock lets code that reads a missing field pass.
- Give each outcome its own double (success, timeout, 500, malformed body) so the wrong branch cannot satisfy the test.
- Assert on calls only when the call is the contract (an email was sent once, with this recipient). Do not assert call order or counts otherwise.
- Pass dependencies in (constructor or argument) so the test can supply a fake. A direct `new StripeClient(process.env.KEY)` inside the function forces module-level patching.
- Production classes carry production methods only. Cleanup that only tests call belongs in test helpers.

## Fixtures and test data

- Build data through the real creation path: factories that call the same constructors, services or migrations the app uses. A fixture that inserts rows or sets fields directly can create states the application forbids, and can hide initialization the real path does (default records, directories, permissions, audit fields).
- Keep each test's data visible in the test: name the fields that matter to the case; let a builder fill the rest with valid defaults.
- Use unique values per test (ids, emails) or isolate the store, so tests do not collide when run in parallel.
- Do not share mutable fixtures between tests. Share expensive immutable setup (schema, reference data) once per run.
- Never commit production data or secrets into fixtures.

## Keep the suite fast

Target a unit run under about 10 seconds and the full suite under a few minutes; a slow suite stops being run before commits.

- Profile first: the runner's duration report (`--durations=20`, `--slowTestThreshold`, `jest --verbose`). Fix the few slowest tests, not all of them.
- Remove real waiting: fake timers, injected clocks, event-based waits.
- Run test files in parallel; make state per-test or per-worker to allow it.
- Reuse expensive setup: start the database or server once; reset between tests with a transaction rollback or truncate instead of recreating the schema.
- Move large tests out of the commit loop (separate command or CI stage), without deleting them.
- Run only affected tests locally; run everything in CI.
