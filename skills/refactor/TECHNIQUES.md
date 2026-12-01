# Refactoring techniques

## Characterization tests

Goal: a net that catches any change in observable behavior, not a spec of what is right.

1. Call the code through the interface callers use. Do not test private helpers you are about to move.
2. Choose inputs by branch boundaries, not at random: every comparison's two sides (`4999`, `5000`), empty, one, many, null or missing, each enum or code, each flag combination. A 3 x 4 x 8 grid costs a loop, not a page of tests.
3. Record actual outputs. Where an output looks wrong, keep the assertion and add a comment with the date and "current behavior"; a surprising case is a question for the user, not a fix.
4. Keep an oracle when the grid is large: copy the original function into the test file as `legacy` and assert `new(x) === legacy(x)` for the whole grid, then delete the copy when the refactor is merged.
5. Check the net catches something: break one branch on purpose and confirm a test fails.

When the code cannot be called in a test (I/O, clock, globals, constructors that connect), create the narrowest seam first: pass the dependency as a parameter with the old one as the default, wrap the static call in a one-line function you can replace, or extract the logic into a pure function and leave the I/O in the shell. Do this with the smallest edit that is obviously behavior-neutral.

## Mechanical steps and their traps

- **Extract function:** early `return`s, loop `break` and `continue`, and variables assigned in the block are the usual breakage. Pass in what is read, return what is written.
- **Merge copies:** `diff` first. Parameterise the differences (options object, strategy function, table) and keep each caller's defaults. If a difference looks accidental, keep it and ask.
- **Inline / remove pass-through:** the deletion test. If deleting the layer makes its complexity reappear at every caller, it earns its place; if it only forwards, remove it.
- **Rename and move:** names used through strings (JSON, SQL, templates, routes, event types, config, docs, logs and dashboards) are invisible to the compiler. Search for the string form too.
- **Replace conditional chains with a table** only when branches differ in data, not in logic. Keep evaluation order if conditions overlap.
- **Remove flag parameters** by splitting the function, keeping both names exported until callers move.
- Prefer many one-concept commits over one large one; each leaves tests green.

## Deleting code safely

Evidence order, cheapest first: static references (including tests), runtime-built names, convention-loaded files (directories scanned at startup, `bin`, hooks, migrations, plugins), packaging and ops (`package.json` scripts, CI, Docker, cron, infra), documented public API and anything other repositories import, then history (`git log -S name`, `git blame` for why it exists) and, if the project has coverage or production logs, whether it ever runs. Code that can only be reached by an external caller is not dead; ask or deprecate. Remove in a separate commit with a message that states the evidence. Commented-out code, unused imports and unexported unreferenced functions are safe once the file's dynamic loaders are ruled out.

## Deciding what to tidy and when (after Kent Beck)

Tidy before the change when the change will be easier and the tidying is small and safe (minutes). Tidy after the change when it clarifies what you just wrote. Tidy later when it is not on the path of any change you are making; write it down instead. Never mix a tidying and a behavior change in one commit. Tidyings that pay: guard clauses instead of nesting, extracting the helper you are about to reuse, naming an explaining variable, deleting dead code, moving declarations next to their use, normalising symmetry between similar code, reading order top to bottom.

## Duplication judgement

Duplication of knowledge (same rule, rate, format or validation in several places) must be removed: it makes the next fix miss a copy. Duplication of shape (similar loops with different meaning) usually should not, since a shared abstraction couples things that change for different reasons. Wait for the third occurrence and for the copies to agree on what varies. A parameter list that keeps growing means the abstraction was wrong.

## Deep modules

Prefer a small interface hiding a lot of behavior. Signs of a shallow module: the interface is nearly as complicated as the body, callers must know ordering or internals to use it, a change in one concept edits many files (change amplification), a wrapper adds a name and no decision. Merge or deepen shallow ones; split a deep module only along a real change boundary.

## Large changes: strangle, do not rewrite

1. Put a facade in front of the old code that all callers use, with the old behavior behind it.
2. Build the new implementation behind the same facade, selected by a flag or per-caller.
3. Shadow-run: call both on real or recorded inputs and diff the outputs (log mismatches, return the old result) until they agree.
4. Move callers over a slice at a time; each slice ships and can be reverted alone.
5. Delete the old path and the flag last, in its own change.

For a public API use parallel change (expand, migrate, contract): add the new form, move callers, remove the old form in a later release. For schemas and data, see the `database` guidance on expand and contract.
