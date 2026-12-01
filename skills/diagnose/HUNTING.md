# Hunting the cause

## Bisect anything with a signal

- **Commits:** `git bisect start <bad> <good>; git bisect run <script>`. The script exits 0 for good, 1 to 124 or 126 to 127 for bad, and 125 for "cannot test this commit" (does not build, missing fixture). Make the script self-contained, since checkouts change underneath it, and reinstall dependencies when the lockfile differs. When history is squashed or the culprit is a merge, bisect with `--first-parent` first.
- **Data:** halve the input file, request set or table slice until the smallest failing piece remains (delta debugging). Remove elements one at a time afterwards.
- **Config and flags:** flip half the differences between the failing and working configuration at a time.
- **Dependencies:** pin and unpin by halves, or bisect on lockfile commits.

Read the culprit commit's diff for the mechanism, not just its message. Messages are intentions: a commit titled "faster normalize" that drops accent stripping is the cause even though its comment says unicode "moved elsewhere". Check what else depends on the thing it changed (here: search shares `normalize`), because the same commit broke every consumer and the user reported one.

## Hypotheses that discriminate

A useful hypothesis names an observation that would be different if it were true and, ideally, a different observation for its rivals. Order by likelihood and by cost of testing, and test the cheap discriminator first. Change one variable at a time. Prefer a debugger or REPL for state, then targeted logs at boundaries that separate hypotheses, never "log everything and grep". Do not stop at the first confirmation if a second cause would explain the same symptom: check the numbers (how many rows, how often, which inputs) against what the cause predicts. If it explains only part of the failures, there are two bugs.

## Trace the wrong value upstream

A visible symptom is usually downstream of the real defect: a formatter prints `NaN` because the API renamed a field, a database overflows because milliseconds were treated as seconds, a null pointer is raised far from where the null was created. At each hop ask "is the value already wrong here?" and move to the producer. Defensive code at the symptom (default zero, widen the column, catch and ignore) turns a loud bug into silent bad data.

Boundaries where values go wrong: units (seconds/milliseconds, cents/dollars), timezones and date-only strings, encodings and Unicode normalization, nullability and missing versus empty, case, integer width and float rounding, serialization (JSON drops `undefined`, converts dates, loses `BigInt`), schema versions, duplicate or out-of-order delivery, and renamed or renumbered fields.

## Memory growth and leaks

Confirm growth with a loop that repeats one operation (open and close, request and response, mount and unmount) a few hundred times and records memory after a forced collection. Growth per cycle after warm-up is the signal. Take heap snapshots after cycle N and after cycle 2N and diff what was allocated and is still retained, ranked by retained size. Typical retainers: listeners and subscriptions never removed, timers and intervals, closures holding large scopes, unbounded caches and maps keyed by request or user, in-flight promises that never settle, global arrays used as logs, detached DOM nodes, and unclosed streams, sockets and file handles (check descriptor counts as well as memory). In native code use the sanitizer or checker the toolchain offers (AddressSanitizer for use-after-free and overflows, ThreadSanitizer for races, LeakSanitizer or Valgrind for leaks); a bug that disappears under a debugger or sanitizer build is a timing or layout hint, not a cure.

## Crashes and corruption

Keep the crash signature, build identity and stack traces for all threads. Ask who owns the memory or resource and who frees it, and whether another thread or a late callback still holds a reference. Data corruption: find the earliest boundary where a record is already wrong by comparing one traced record at each hop (producer, queue, transform, storage, consumer). A validation error far downstream is often correct detection of upstream corruption.

## After the fix

- Restore the signal against the original, unminimised scenario, not only the reduced test.
- When cheap, undo the fix and watch the test go red again; if you forced the red by mutating a fixture, diff against a pristine copy so you know the mutation landed.
- Search for variants. Define the mistake as a causal rule, run the query against the known-bad site first (it must hit; if the site is already fixed, run it against the pre-fix revision), then widen identifiers and syntax only where the same mistake could occur, and read each candidate's callers and guards. Say what the search did not cover: generated code, dynamic dispatch, string-built names, other repositories, external consumers. Zero results from a narrow query is not evidence of absence.
- Put the cause in the commit or PR message so the next person learns it.
- If no honest seam exists for a regression test (the bug only shows with several collaborators, or needs production data), say that: the architecture is preventing the bug from being locked down, which is itself a finding.
