# Property-based and boundary testing

A property test states a rule that holds for every valid input and lets a generator hunt for a counterexample. Reach for it when examples alone cannot pin the rule down.

## When it pays

- Parsers, serializers, encoders: `decode(encode(x)) == x`.
- Allocators, splitters, mergers, schedulers: totals conserved, nothing lost or duplicated, output within one unit of the exact share.
- Normalizers, sorters, dedupers, formatters: applying twice equals applying once; output sorted; a permutation of the input.
- Validators: every generated invalid input is rejected, every valid one accepted.
- State machines and stores: any sequence of operations keeps the invariant (balance never negative, no duplicate id).
- A slow but obviously correct version exists: compare the fast code against it on random input (oracle). Use this before and after an optimization.

Skip it for glue code, one-line mappings and anything whose expected value is just a restatement of the code.

## Properties to look for

| Kind | Example |
| --- | --- |
| Round trip | parse(format(date)) equals date |
| Idempotence | slugify(slugify(s)) equals slugify(s) |
| Invariant | sum(parts) equals total; output length equals input length |
| Bound | each share differs from the exact share by less than 1 |
| Order | merged intervals are sorted and non-overlapping |
| Oracle | optimized(x) equals simple(x) |
| Metamorphic | adding an irrelevant record leaves the aggregate unchanged |
| Rejection | any input outside the contract throws the documented error |

Round trips alone can pass when encoder and decoder share the same bug. Add a few hand-written examples with literal expected output for the format itself.

## Using a library

Use what the repo already has. Otherwise: `fast-check` for JavaScript and TypeScript, `Hypothesis` for Python, `jqwik` for Java, `proptest` or `quickcheck` for Rust. Each is a test dependency, so name it in one line to the user before adding it. Without a library, a seeded loop of 1,000 to 5,000 random inputs works for a single property and needs no dependency; print the seed and the failing input.

- Generate valid inputs by construction (build a sorted list, build a valid date), not by filtering random values, which wastes runs and hides gaps.
- Include the awkward values the generator will not find by luck: zero, empty, one element, duplicates, the maximum, negative numbers, unicode, equal keys.
- Keep runs fast: 100 to 1,000 cases per property in the default suite; more in a nightly job.
- When a property fails, the library shrinks the input. Copy the shrunk input into a plain example test with its expected value. The example stays in the suite after the generator is changed or the seed is lost.
- A failure from a generator is a finding: decide whether the code or the property is wrong before editing either.

## Boundary checklist

For every input range, test the value on each side of every threshold:

- numbers: 0, 1, -1, the limit, limit plus one, non-integer, NaN, very large
- sizes: empty, one, exactly the page or batch size, one more
- text: empty, whitespace only, unicode, longest allowed, one over
- time: midnight, month and year end, leap day, DST change, timezone offset, the exact expiry instant
- equality and ties: equal keys, equal timestamps, first-wins versus last-wins

## Strength check

After writing tests, break the code in a scratch copy, one change at a time, and run the suite:

- swap `<` and `<=`, `+` and `-`, `&&` and `||`
- delete a validation or a branch
- change a constant by one
- return early, or return the input unchanged

A change that leaves the suite green is a missing test. Mutation tools automate this: Stryker (JavaScript, TypeScript), mutmut or cosmic-ray (Python), PIT (Java). A line that is covered but whose mutants survive is covered without being checked.
