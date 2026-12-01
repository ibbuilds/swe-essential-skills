# Secrets, crypto and privacy

## Secrets

- **Where they live:** the platform's secret store or injected environment, never source, fixtures that look real, client bundles (`NEXT_PUBLIC_*`, `VITE_*` and `REACT_APP_*` variables are shipped to every browser), container image layers, or the URL. A secret that was committed is compromised: rotate it first, then remove it from history.
- **Give each consumer its own scoped, rotatable credential** with the least permission it needs, and make rotation a config change.
- **Never in logs, errors or telemetry.** Direct leaks are easy to see. The ones that ship are two changes that each look harmless:
  - **Holder:** a credential stored as a field on an object that serializes itself (Python `dataclass` and `attrs` `repr`, `asdict`, pydantic `model_dump`, `NamedTuple`; JavaScript class fields seen by `JSON.stringify`, `util.inspect`, spread, `toJSON`).
  - **Sink:** code that serializes whole objects or every argument (`logger.info(msg, obj)`, `JSON.stringify(config)`, `span.set_attribute(k, obj)`, an error reporter attaching "context", a request object logged "for debugging").
  - **Errors carry requests.** HTTP clients attach the request to the error (`error.config`, `error.request`, `error.response.config`), so logging the error logs the `Authorization` header, an API key in the query string and the body. Check the type of every error you log and the logger's serializer: many spread an error's own properties into the log line.
  - **URLs are secrets too** when they hold tokens, signatures or keys in the query string; log `origin + pathname`.
- **Log by allowlist.** Build the debug record from named safe fields (method, host, path, status, timeout, retry count, correlation id). Key-name redaction misses the next field someone adds, a secret in a nested value or in a URL.
- **Fix the holder as well when you own it:** exclude the field from every generated path (`repr=False` plus `exclude=True` for pydantic, a `#private` field or non-enumerable property in JavaScript), wrap values in a redacting type (`SecretStr`), or do not store the secret on the object (read it at call time, hold it in a closure). Raw access such as `vars(obj)`, `__dict__` or `pickle` bypasses field flags; fix those at the sink.
- **Prove it with the sink's own serializer:** run the failing path, capture everything written to stdout, stderr and the logger, and assert the secret strings are absent while the useful non-secret fields are present. A log line that no longer helps debugging is also a failed fix.
- **Comparing secrets:** constant-time (`crypto.timingSafeEqual` after a length check, `hmac.compare_digest`, `subtle.ConstantTimeCompare`).

## Crypto

Use the platform or a vetted library (libsodium, the language's `crypto`/`cryptography` package); do not design primitives or protocols.

| Need | Use | Avoid |
| --- | --- | --- |
| Password storage | Argon2id (memory at least 19 MiB, 2 iterations, 1 lane); else scrypt (N=2^17, r=8, p=1) or bcrypt (cost 10 or more, input limited to 72 bytes); PBKDF2-HMAC-SHA256 only where required (600,000 iterations or more). Unique salt per user (libraries do it). | MD5, SHA-1, SHA-256 alone, any fast hash, reversible encryption |
| Random tokens, session ids, reset links, API keys | At least 128 bits from the CSPRNG (`crypto.randomBytes`, `secrets.token_urlsafe`), stored hashed (SHA-256 is fine for high-entropy tokens), compared in constant time, with an expiry | `Math.random`, `random`, timestamps, incrementing ids, UUIDv1/v7 as a secret |
| Message integrity (webhooks, signed URLs) | HMAC-SHA-256 over the raw body plus a timestamp, checked within a small window (about 5 minutes) and compared in constant time; reject unsigned and stale requests; make handlers idempotent against replays | Verifying a re-serialized JSON body, comparing with `==` |
| Encrypting data | AEAD: AES-256-GCM or ChaCha20-Poly1305 with a fresh random 96-bit nonce per message (never reuse with a key), or libsodium `secretbox`; keys in a KMS or secret store with a rotation plan | ECB or unauthenticated CBC, hard-coded keys and IVs, a password as a key without a KDF |
| Signing tokens (JWT) | Pin the algorithm and key per issuer, verify `exp`, `iss`, `aud`; short access tokens, revocable refresh tokens | Accepting the header's `alg`, `none`, secrets under 256 bits |
| TLS | Verification on. Fix the certificate problem instead of disabling checks | `rejectUnauthorized: false`, `verify=False`, `InsecureSkipVerify` in anything that ships |

## Privacy

Privacy failures are mostly decisions made quietly while building: what is collected, copied and kept.

- **Minimize at design time.** For each new field ask what feature breaks without it. Collect the coarse value (age band, country) when that is enough. Do not log, track or return a field "in case".
- **Map the copies before deleting anything:** primary DB, search index, cache, analytics events, logs, error reports, exports, queue payloads, backups, vendor systems. Retention and deletion must name each one.
- **PII in logs, URLs and analytics:** emails, names, phone numbers, addresses, IPs, free-text user content and LLM prompts and responses count. Keep ids in logs, not the person's data; keep PII out of URLs (they are logged by every proxy). Mask or hash where a join key is needed.
- **Return only needed fields** from APIs and to LLMs; do not ship the whole user row to a client and let the UI hide it.
- **Retention:** every table or topic holding personal data gets a retention rule enforced by a job, not a promise. Soft deletes are not deletion when the law or the user asked for erasure.
- **User rights flows** (export, correction, deletion) are product features with owners; implement them against the copy map. Backups can age out on schedule rather than be rewritten; say so plainly instead of promising instant erasure.
- **Sensitive categories** (health, biometrics, precise location, children's data, payment data) need explicit product and legal review: name the category in the report and stop at the engineering controls (encryption at rest, access logging, narrow access) rather than certifying compliance.
- **Third parties:** sending PII to a vendor or an LLM API is a data transfer. List the fields, the vendor's retention and training terms, and whether the user was told.

Stating a regulation applies or does not is outside this skill; flag the data class and the decision a person must make.
