# Evals that tell the truth

An eval is useful when a change in its score predicts a change users would notice. Most failed evals measure generic qualities ("helpfulness", "coherence") that nobody observed failing. Start from real failures.

## 1. Find what is failing (error analysis)

1. **Collect 30 to 100 real traces.** Production logs, or the current prompt run over realistic inputs. With no traces yet, write synthetic inputs along 3 to 5 dimensions that change the right answer (user type, topic, input length, language, adversarial or not), combine them into varied tuples, and have a model draft inputs from each tuple; review them by hand.
2. **Read each trace and write one note on the first thing that went wrong**, in plain words ("cites a plan we do not sell"). Only the first failure: later ones are usually caused by it.
3. **Group the notes** into 3 to 8 categories from the notes themselves, then count them. Done when every note has a category and the counts are sorted.
4. **Fix before measuring.** Many top categories are bugs in code, retrieval, tool schemas or missing context, not the prompt wording. Write a check only for failures that would come back after the fix.
5. **Repeat on fresh traces** after major changes, and add every production failure you see to the eval set.

## 2. Checks

- One check per failure category, pass or fail. No 1 to 5 scales and no "overall quality" score: raters and judges disagree about the gap between a 3 and a 4.
- Code first: schema validity, exact field values, regexes, length, forbidden strings, whether a cited id exists, whether a ticket number leaked. Many "subjective" failures reduce to a keyword or API check once you know the domain.
- An LLM judge only for what code cannot decide (tone, faithfulness, completeness).
- Do not score generation with similarity metrics (ROUGE, BERTScore, embedding distance). They measure overlap; they suit retrieval ranking.
- Keep a guardrail set apart from the eval set: cases that must never fail (injection, PII, forbidden actions) and run on every change.
- Size: 10 to 30 cases to start, 100 or more before you trust a difference of a few points. Cases cover the failure categories in proportion to their importance, not their frequency alone.
- Models vary run to run. Run each case 3 times for anything non-trivial and report the pass rate per case; a case that passes 1 of 3 is a finding, not noise.

## 3. Writing a judge

One judge per failure mode, with four parts:

1. The single criterion, stated as a task ("decide whether the email's tone matches the client persona").
2. Pass and fail definitions in concrete terms taken from your error analysis.
3. Two to four labeled examples, including one borderline case, each with a short critique. Take them from the train split.
4. Structured output with the critique first and the verdict last (`{"critique": "...", "result": "Pass" | "Fail"}`), so the judge reasons before committing.

Give the judge only what it needs (the output, the relevant input, the retrieved context for faithfulness), not the whole trace. Use a stronger or equal model for the judge than the feature when the criterion needs subtlety, and keep the judge's model and prompt versioned like any prompt.

## 4. Trusting a judge

An unvalidated judge is an opinion. Validate it against your own labels:

1. **Label by hand**: about 100 outputs for this one criterion, ideally 50 pass and 50 fail even when real traffic is skewed, because you need enough failures to measure how often the judge catches them. The labeler is someone who knows the domain.
2. **Split** into train (10 to 20%, the only source of few-shot examples), dev (40 to 45%, for iterating) and test (40 to 45%, untouched until the end). An example in the prompt that is also in dev or test inflates the score.
3. **Measure TPR and TNR on dev**, not accuracy. TPR is how often the judge says pass when a human did; TNR is how often it says fail when a human did. A judge that always says pass scores 90% accuracy on 90% passing traffic and catches nothing.
4. **Iterate to above 0.9 on both** (0.8 is the minimum worth shipping). Read every disagreement. A false pass means tighten the fail definition or add an edge example; a false fail means clarify the pass definition. If one rate stalls, split the criterion into smaller checks, use a stronger judge model, or re-examine the labels, which may be inconsistent.
5. **Run once on test** and report TPR and TNR with their counts. Do not tune after seeing test results; get new dev data instead.
6. **Estimate the true pass rate on unlabeled traffic** with the correction `theta = (p_observed + TNR - 1) / (TPR + TNR - 1)`, clipped to 0 to 1, with a bootstrap confidence interval. It is invalid when TPR + TNR is near 1 (the judge is no better than chance).

Re-validate when the judge model, the judge prompt or the product's output style changes.

## 5. Changing a prompt or model

1. Score the current version first. Without a baseline "better" means nothing.
2. Make one change at a time, with a stated reason from the failure categories. Two to four candidates per round.
3. Run each on the same cases, three runs. Keep one only if it beats the baseline on cases it was not tuned on and does not regress the guardrail set.
4. Stop when two rounds bring no gain. Overfitting to the dev set is the usual cause of "improved in eval, worse in production": hold out a test slice you look at only at the end.
5. A model change repeats the whole run, because prompts tuned for one model often carry instructions the next one over-applies.

## 6. Reporting

<eval-report>
**Cases:** <N> from <source: traces, synthetic>; categories: <list with counts>
**Checks:** <code checks> · <judges, each with TPR / TNR on test and n>
**Score:** baseline <x/N> → candidate <y/N>; 3 runs; flaky cases: <list>
**Regressions:** <guardrail cases failed, if any>
**Run:** `<one command>` · cost per run <$>
</eval-report>

## 7. Running evals

- One command, offline where the model client is fakeable, with a real-model mode behind a flag. A fake that returns scripted malformed output is the cheapest way to test your parsing, retries and fallbacks without spending tokens.
- Cache nothing in the eval that production would not cache. Record model, prompt version and date with each score.
- Cost: a 100-case run with a judge is cheap next to one bad release; cap spend per run in the script and print it.
