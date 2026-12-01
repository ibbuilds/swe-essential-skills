# Sources for `llm-feature`

Everything is rewritten in this repository's own words. No text was copied.

| Source | License | Used for |
| --- | --- | --- |
| `ai-evals-course/evals-skills` (GitHub): `error-discovery`, `eval-audit`, `write-judge-prompt`, `validate-evaluator`, `evaluate-rag`, `generate-synthetic-data` | Apache-2.0 | Concepts in EVALS.md and RAG.md: error analysis from traces, binary checks, four-part judge prompts, train/dev/test splits, TPR/TNR targets, bias correction with a bootstrap interval, recall@k first, chunking grid search, faithfulness and relevance diagnosis. Underlying writing by Hamel Husain and Shreya Shankar (hamel.dev evals posts), referenced as concepts |
| Anthropic `claude-api` skill and docs (platform.claude.com): prompt caching, tool use, structured outputs, citations, batches, streaming and timeouts, model migration notes | Anthropic docs | Prefix design and cache economics, minimum cacheable prefix varying by model, forced `tool_choice` removal on newer models, citations incompatible with `output_config.format`, SDK retry and timeout defaults, batch pricing ratio, effort guidance. Prices are not copied; the skill says to read them live |
| OWASP Top 10 for LLM Applications 2025 (genai.owasp.org) | CC-BY-SA 4.0: concepts only | LLM01 prompt injection, LLM05 improper output handling, LLM06 excessive agency, LLM07 system prompt leakage, LLM10 unbounded consumption, as headings and ideas; no text reused |
| Simon Willison, "the lethal trifecta" (simonwillison.net, 2025) | Concept only | Private data plus untrusted content plus an exfiltration channel |
| Legacy suite of this repo: `git show 35cc01c:skills/swe-essential-skills-software-security/references/model-tool-boundaries.md` | MIT (this repo) | Authority outside generated content, approval scope binding, adversarial proposals sent to the dispatcher, observe effects not refusals |
| Prior `llm-feature` skill in this repo | MIT (this repo) | Kept: eval set before prompt, prompts as files, validated typed output, model and price from current docs, per-call cost and latency log (baseline-proven) |

Not used: CC-BY-SA text (OWASP, Trail of Bits), MPL, unlicensed repositories.
