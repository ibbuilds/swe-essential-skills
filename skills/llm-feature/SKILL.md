---
name: llm-feature
description: 'Building or changing a feature that calls an LLM. Use when the user wants to add AI, a chatbot, an agent, tool use, RAG, summarization, extraction, classification or generation with a model, change a prompt or model, cut LLM cost, or says "the AI output is bad", "improve the prompt", "which model", "add evals", even when the prompt looks like a one-line string or the model name seems well known. Load alongside claude-api (SDK only). To threat-model an LLM app use security.'
metadata:
  type: technique
---

**An LLM feature** is code whose core logic is a prompt, so it gets code discipline: evals, versioned prompts, validated output, measured cost.

Open the reference that matches the work:

- Evals, judges, or output that is bad for unknown reasons: [EVALS.md](EVALS.md)
- Tools, agents, MCP, anything the model acts through: [TOOLS.md](TOOLS.md)
- Retrieval, citations, "chat with our docs": [RAG.md](RAG.md)
- Cost, latency, caching, batching, streaming, timeouts: [COST.md](COST.md)

## Method

1. **Contract.** Input, output shape, what a good answer is, what must never happen, and the cost and latency each call may have. Done when every line is checkable.
2. **Evals before the prompt.** Existing feature: read 30 to 100 real outputs and fix the biggest cause first ([EVALS.md](EVALS.md)). New feature: 10 to 30 cases including empty, very long, wrong-language and injected-instruction inputs. Check in code wherever possible. Done when one command prints a score; for an existing feature, when the current prompt has one.
3. **Model from current docs.** Call the Skill tool with `claude-api` for IDs, prices, context and features; memory goes stale. Start with the cheapest model that might pass and move up on eval evidence, and sweep effort before building a model cascade. Done when the ID and its price are cited with the docs date.
4. **Prompt in a file** such as `prompts/<feature>.md`, loaded by code and versioned. Give each rule one home: prompt, tool schema or code. Whatever code can enforce (length, forbidden strings, id formats, stripping ticket numbers) is enforced after the call, not requested in prose.
5. **Untrusted text is data.** Customer, document and web text goes in the user turn, delimited, never in the system prompt. Validate the output against a schema, enums and ranges before anything trusts it. Reject a bad value; do not silently repair it. Use structured outputs where the provider has them, and validate anyway.
6. **Bounded failure.** Malformed output gets at most two retries (feed the parse error back), then a typed error or a safe fallback. Retry timeouts, 429 and 5xx with backoff; never 400. Done when a fake client that always misbehaves ends the call in a few requests.
7. **Production wiring.** Timeout per feature, streaming for long outputs, prompt caching for shared prefixes ([COST.md](COST.md)), and one log line per call: model, prompt version, input, output and cached tokens, cost, latency, outcome. Add per-user limits where cost is unbounded.
8. **Run and report** on every prompt or model change, against the previous score on the same cases. Keep a change only if it wins on cases it was not tuned on.

For an agent, authority comes from the session, never from model arguments ([TOOLS.md](TOOLS.md)).

<llm-feature-report>
**Model:** <id> (<$ in / $ out per MTok>, docs <URL, date>)
**Prompt:** `<path>` · **Evals:** `<path>`, <N> cases · **Run:** `<command>`
**Score:** <passed>/<N>; failures: <case: why>
**Per call:** <tokens in / out / cached>, <$>, <p50 / p95 latency>, or not run
**Risks left:** <injection paths, untested inputs, cost at scale>
</llm-feature-report>
