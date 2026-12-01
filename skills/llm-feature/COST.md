# Cost, latency and reliability

Measure before changing anything: log tokens in, out, cached and cache-created per call, with the model, prompt version, latency and outcome. Judge cost per completed task, not per request; a cheaper call that needs more turns or retries is not cheaper. Prices and limits change, so read them from the provider's pricing page or the `claude-api` skill (call the Skill tool with `claude-api`) and cite the date. The ratios below are the stable part.

## Order of levers

Take the free wins first (they do not change answers), then the tradeoffs (measure each against your eval set).

1. **Prompt caching** (below). Often the largest saving for any feature with a long shared prefix.
2. **Input hygiene**: send what the answer needs. Trim chat history, deduplicate retrieved chunks, summarize or drop old tool results, and keep boilerplate out of the prompt. Count tokens with the provider's token-counting endpoint, not a different tokenizer.
3. **Output hygiene**: output tokens cost several times the input price and drive latency. Set `max_tokens` to the real ceiling (hundreds for a classifier), ask for terse structured output, and do not request reasoning text you will not read.
4. **Batching** for work nobody waits on: the batch API runs asynchronously at about half price. Results come back in any order, so key them by your own `custom_id`; handle per-item errors and expiry; it cannot be combined with fast mode.
5. **Effort and thinking**: effort is the dial between thoroughness and spend. Chat, classification and high-volume routes often hold quality at low or medium; coding and long agentic work reward high. Sweep effort per route against the eval set before touching the model, since one model at lower effort also keeps one cache.
6. **A smaller model** where the eval says it passes. Start new features on the cheapest model that might work. A router or cascade (cheap first, escalate on low confidence or validation failure) is worth its complexity only after measuring that a single smaller model fails, because each model has its own cache.
7. **Budgets and limits**: per-user and per-tenant request and token caps, a spend alarm, and a hard step cap on agent loops. Unbounded consumption is both a cost and an availability risk.

## Prompt caching: design the prefix

The provider renders `tools`, then `system`, then `messages`, and caches a prefix up to a marker (`cache_control`). The cache key is the exact bytes, so one changed byte anywhere before the marker invalidates everything after it.

- **Stable first, volatile last.** Instructions, examples and reference documents go before the marker. Anything that changes per request goes after it: today's date, the user's name, the question, retrieved passages, per-request ids. The classic mistake is a timestamp or a greeting at the top of the system prompt.
- **Put the marker at the end of the shared part**, not the end of the request. A marker (or a top-level "automatic" marker) that lands after unique content writes a new cache entry on every call and never reads one.
- **Silent invalidators**: timestamps, random or per-user ids in the prefix, unsorted JSON keys, a tool list that varies by user or request, changing `model` or thinking settings, and editing earlier messages in a conversation. Keep tool definitions deterministic and sorted.
- **Economics**: a cache write costs about 1.25 times the normal input price (more for the longer TTL), and a read about a tenth. The default lifetime is 5 minutes, refreshed on each hit; a 1-hour option exists for traffic that arrives less often than every 5 minutes. A prefix used once loses money; one reused within the window wins from the second request.
- **Minimum size**: prefixes below a model-specific minimum (roughly 512 to 4,096 tokens depending on the model) silently do not cache. Check the table for your model before assuming it works.
- Up to 4 markers per request: use them at stability boundaries (tools never change, documents change daily, conversation changes per turn). In multi-turn chats, move a marker to the latest turn so the whole history is read.
- **Verify** with the response's usage fields: `cache_creation_input_tokens` on the first call, `cache_read_input_tokens` on the next. Zero reads across repeated calls means an invalidator is at work. Add a test with a fake client that compares the prefix bytes across two calls with different users and dates.

## Streaming and timeouts

- **Stream** anything with long output, large `max_tokens` or an interactive user: it avoids HTTP timeouts, and the first token arrives in a fraction of the total time. Use the SDK's final-message helper when you only need the complete result. Non-streaming requests with very large `max_tokens` are rejected by the SDK for this reason.
- Set a timeout per feature from its latency budget, not the SDK default (10 minutes). SDKs retry timeouts, so wall-clock can reach timeout times (retries + 1); set both.
- **Retry only what can succeed**: connection errors, timeouts, 408, 409, 429 and 5xx (including the overloaded status) with exponential backoff, jitter and a cap on attempts, honoring `retry-after`. Never retry a 400: fix the request. Retried requests are billed if they run, so cap total attempts per user action.
- Make side effects idempotent before adding retries around a tool-using call.
- Check `stop_reason` on every response: `max_tokens` means truncated output (do not parse it as complete), `refusal` carries no answer, `pause_turn` means continue the turn. Plan a fallback for refusals on the primary model where the provider offers one.
- Long turns on the strongest models can run many minutes: show progress, stream, and put the work in a job queue rather than a web request.

## Latency levers

Where the time goes decides the fix: time to first token (input size, cache misses, model, queue), then generation time (output length, model speed, effort). In order: stream; cache the prefix; cut output tokens; lower effort; use a smaller model; run independent calls in parallel; where offered, pay for a faster serving mode (higher price per token). Measure p50 and p95, not the mean.

<cost-report>
**Baseline:** <tokens in / out / cached>, <$ per call>, <p50 / p95>, volume <calls per day>
**Changes:** <lever: before → after, from usage fields or a worked estimate>
**Quality check:** <eval score before and after>
**Prices from:** <docs URL and date>
</cost-report>
