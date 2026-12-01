---
name: security
description: 'Secure construction and threat modelling. Use when building or changing code that takes untrusted input or handles identity: login, sessions, roles, URL fetchers, webhooks, uploads, downloads, SQL, shell or file paths, HTML output, tokens, secrets, PII, logged config, an LLM tool or agent, an AI step in CI; or "threat model", "is this safe", "harden", "SSRF", "IDOR", "XSS", even when the happy path works. A diff review is the built-in /security-review; packages are deps.'
metadata:
  type: technique
---

**Secure construction** means the exploit input fails and the legitimate input still works at every entry point. The risk hides in plain requests: "fetch this URL", "serve this file", "log the config".

## Method

1. **Name the boundary.** List what an attacker controls (request fields, filenames, uploaded bytes, webhook payloads, other users' text, fetched pages, model output and tool arguments) and the sink each reaches (query, path, shell, request, HTML, log, prompt). A new boundary, data class or integration also gets a short threat model: [THREAT-MODEL.md](THREAT-MODEL.md). Done when each pair has a named control.
2. **Take authority from the server.** Identity, tenant and role come from the verified session or an application-built context, never from a request field or a model-supplied argument. Check ownership at every entry point (list, export, bulk, jobs, tool calls) by querying `id AND owner`; answer "not yours" exactly like "does not exist".
3. **Control the sink.** Read the file for the class you touch first:
   - sessions, authn, injection, XSS, CSRF, deserialization: [WEB.md](WEB.md)
   - outbound URLs, webhooks, image proxies, file paths, uploads, downloads: [SSRF-AND-FILES.md](SSRF-AND-FILES.md)
   - secrets, logs and telemetry, crypto, PII and retention: [SECRETS-AND-PRIVACY.md](SECRETS-AND-PRIVACY.md)
   - LLM tools, agents, RAG, rendering model output, AI steps in CI: [LLM-AND-AGENTS.md](LLM-AND-AGENTS.md)
4. **Write the attack as a test** with the control in place: hostile input is refused, nothing was fetched, written or logged, and the legitimate case still passes.

## Judgment calls

- **Check the parsed form, at the moment of use.** Parse the URL, resolve the path, decode once, then compare; regexes on raw strings lose to encodings (decimal IPs, `%2e%2e`, IPv4-mapped IPv6). Repeat a registration-time check when the value is used: DNS, files and permissions change in between.
- **Allowlist what leaves the system:** fields returned to a client or model (never a whole row), keys logged, hosts fetched, image origins rendered, tools an agent may call. A denylist leaks the next field someone adds.
- **Model output is untrusted input,** and so is any error object that carries a request. Rendering, fetching or logging them needs the same controls as user input.
- **Deny on failure:** a failed lookup, bad token, missing session or timeout in a check refuses the request.
- **Use the framework's parameterization, escaping, sessions and crypto.** Passwords: Argon2id (19 MiB, 2 iterations, 1 lane), else scrypt or bcrypt cost 10+. Tokens: 128+ random bits, stored hashed, with an expiry. Compare secrets in constant time.
- Packages, lockfiles and pinned actions: call the Skill tool with `deps`. Model evals and cost: call the Skill tool with `llm-feature`.

## Calibration

Report an issue only when attacker-controlled input reaches a dangerous sink and no control on the path stops it. Framework defaults (ORM binding, JSX escaping) and operator-set config are not findings. Zero findings is valid; say what you could not run (live service, network, DNS). Pre-existing problems get one line each, unfixed.

End with the boundaries and controls, the attack tests and what they showed, and what is not verified.
