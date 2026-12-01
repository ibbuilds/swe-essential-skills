# Web: authn, sessions, authorization, injection, output

Read the section for the class you are touching. Each rule gives the reason, because the failure is usually a variant the rule's wording does not cover.

## Authentication and sessions

- **Use the platform's session or identity library.** A hand-written login, JWT parser or reset flow is where the bugs are. Pin the accepted signing algorithm and key on verification (`alg: none` and RS256-to-HS256 confusion both come from trusting the token's own header), and check `iss`, `aud` and `exp`.
- **Cookie sessions:** `HttpOnly`, `Secure`, `SameSite=Lax` (or `Strict`), a random session id of at least 128 bits, a new id on login (session fixation), server-side invalidation on logout and password change. Cookie auth needs CSRF protection on every state-changing route: `SameSite` plus a per-session token or an `Origin` check. Bearer tokens in a header do not.
- **Login and reset:** rate limit by account and by IP, return the same message and similar timing for unknown user and wrong password, make reset tokens random, single-use, short-lived and stored hashed, and invalidate other sessions after a reset.
- **Never put tokens in URLs** (they land in logs, referrers and browser history); a signed URL that must exist is short-lived and scoped to one object.

## Authorization

Authentication proves who; every entry point must still decide what.

- **Object level (IDOR):** `SELECT ... WHERE id = ? AND owner_id = ?` using the owner from the session. Fetching by id and comparing afterwards works until someone adds a code path that forgets the comparison. Tenant id belongs in every query of a multi-tenant table, not just the "main" ones.
- **Every entry point, not just the route you were editing:** list, search, export, bulk, GraphQL resolvers and nested fields, background jobs, webhooks, websocket messages, admin tools, and LLM tool calls. A fix to `GET /invoices/:id` that leaves `/invoices/export` open is the common miss; grep for the model or table name to find siblings.
- **Function level:** admin routes need a role check on the server; hiding a button is not one.
- **Mass assignment:** bind request bodies to an explicit allowlist of fields. `Object.assign(user, body)` or `update(**request.json)` lets a caller set `role`, `owner_id` or `is_admin`.
- **Missing and forbidden look the same** (404 for both) so ids cannot be enumerated; keep the real reason in server logs.
- Check permission before the side effect and inside the same transaction when state can change between check and use.

## Injection

The cause is always data crossing into code; the fix is to keep them in separate channels.

- **SQL:** bind parameters for every value, including `LIMIT`, `IN (...)` lists (generate placeholders) and `LIKE` patterns (escape `%`, `_`). Identifiers (column, table, sort direction) cannot be bound: map user input through an allowlist. ORM raw escapes (`.raw()`, `text()`, `$queryRawUnsafe`, template-literal helpers used with plain strings) are string concatenation again.
- **NoSQL:** reject objects where a string is expected (`{"$ne": null}` in a login body), and cast query inputs to the expected primitive type.
- **OS commands:** do not build a shell string. Use the argv form (`execFile`, `subprocess.run([...])`, no `shell=True`) and put `--` before user values that could start with `-`. If a feature really needs a shell, the input is an enum, not text.
- **Templates:** user text is data in a template, never the template. Rendering a user-provided string as a template (Jinja `from_string`, `eval`, `new Function`, server-side `${}` expansion) is code execution.
- **Header and log injection:** strip or reject CR and LF in anything placed in a header (redirect `Location`, `Set-Cookie`, filenames in `Content-Disposition`), and in log fields that are parsed line by line.
- **Open redirect:** a `next` or `returnTo` parameter must be a same-origin relative path or match an allowlist; parse it, do not `startsWith('/')` (`//evil.com` passes).
- **XML:** disable external entities and DTDs in the parser. **Regex:** user-supplied or user-tested patterns on attacker-sized input are a denial-of-service risk; use linear-time engines or length limits.

## Output and the browser

- **Encode for the context where the value lands:** HTML text, attribute, URL, JavaScript string and CSS each have different rules. Frameworks escape text and attributes by default; the dangerous spots are the opt-outs: `innerHTML`, `dangerouslySetInnerHTML`, `v-html`, `|safe`, `mark_safe`, `{{{ }}}`, and `href`/`src` values (reject `javascript:` and `data:` schemes by parsing the URL and allowlisting `http`, `https`, `mailto`).
- **Markdown and rich text from users:** sanitize the rendered HTML with a maintained sanitizer using an allowlist; never regex it.
- **JSON inside a `<script>` tag:** escape `<` (as `<`) so `</script>` cannot end the block.
- **Content-Security-Policy** (no `unsafe-inline`, nonces for needed scripts) and `X-Content-Type-Options: nosniff` limit the damage of a missed escape; they do not replace escaping.
- **Uploaded or user-hosted HTML, SVG and PDF** run script when served inline from your origin: serve as attachment, or from a separate cookieless domain.
- **CORS:** never reflect the request `Origin` together with `Access-Control-Allow-Credentials: true`; `*` never works with credentials and is only right for truly public data.
- **Clickjacking:** `frame-ancestors` (or `X-Frame-Options`) on pages with state-changing actions.

## Deserialization

- Never deserialize untrusted bytes with a format that can instantiate arbitrary types: Python `pickle` and `yaml.load` (use `safe_load`), Java `ObjectInputStream`, .NET `BinaryFormatter`, Ruby `Marshal`, PHP `unserialize`, Node `serialize-javascript`-style `eval`. Use JSON with schema validation.
- Merging parsed JSON into objects (`_.merge`, deep-assign) with a `__proto__` or `constructor` key pollutes prototypes in JavaScript; use `Object.create(null)` maps or schema-validated copies.
- Signed cookies or tokens that carry serialized objects only protect integrity; they must still be parsed with a safe format.

## Resource abuse

Bound what an anonymous or low-privilege caller can make you spend: request body size, JSON depth, pagination `limit` (cap it), upload size (enforced while streaming, not after buffering), decompressed size, regex input length, outbound fan-out per request, and login or expensive-operation rate. A limit needs a subject (account, IP, API key) and a defined failure (429 with `Retry-After`), or it protects nothing.

## Errors

Return a stable error shape without stack traces, SQL, file paths or internal ids; log the detail server-side with a correlation id. Fail closed: a thrown permission lookup, an unparsable token or a DNS timeout in a check denies the request.
