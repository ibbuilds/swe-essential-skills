# Finding what is worth refactoring

Rank candidates by evidence, not taste. Propose; refactor only what the user picks.

1. **Find hotspots: churn crossed with complexity.** Code that is complex and never changes costs nothing; code that changes constantly and is hard to change costs every week.
   - Churn: `git log --since=6.months --name-only --format= | sort | uniq -c | sort -rn | head -20`.
   - Complexity: file length and the worst function in it (`wc -l`), nesting depth, branches, number of parameters, number of other modules it imports.
   - Add where one bug was fixed twice, where fixes keep landing in the same file (`git log --grep=fix`), and where a small feature touched many files.
2. **Check change friction.** Files that change together without importing each other (`git log --name-only` co-occurrence) point to hidden coupling or one concept split across files. Pick one recent feature and count the files and concepts it needed.
3. **Test each candidate:**
   - **Shallow module:** interface nearly as complex as its body; callers need internals.
   - **Deletion test:** inline it. If complexity vanishes it was a pass-through; if it reappears in every caller it earns its place.
   - **Hypothetical seam:** an interface with one implementation and no test double is speculation; two make a real seam.
   - **Change amplification:** one conceptual change needs edits in many places.
   - **Knowledge duplicated:** the same rule, rate or format defined in several places.
   - **Untested and hot:** needs pinning first; cost goes up, so say so.
4. **Rate each** Strong (hot and fails a test above), Worth exploring, or Speculative. Age, style and unfamiliarity alone are not evidence. State the cheapest intervention (leave it, tidy, extract, strangle) and what would count as success (a number).

<refactor-candidates>
| # | Where | Evidence (churn, size, which test failed) | Proposed change | Rating |
| --- | --- | --- | --- | --- |

Recommended first: <#> because <reason>.
</refactor-candidates>

When the user rejects one for a lasting reason, offer to record it as an ADR so it is not proposed again.
