# Outbound fetches (SSRF), file paths, uploads and downloads

## Server-side requests to user-supplied URLs

Applies to URL fetchers, thumbnail and image proxies, link previews, webhook targets users configure, "import from URL", PDF or screenshot renderers, and OAuth/OIDC discovery URLs. The reason it matters: the server can reach things the user cannot (cloud metadata with credentials, internal admin services, `localhost` databases).

**Order of work for every fetch:**

1. **Prefer an allowlist of hosts** when the set is known (a CDN, a partner). Everything below is for when it is not.
2. **Parse with the URL parser, then check the parsed parts.** Allow only `http` and `https`. Reject userinfo (`http://good.com@127.0.0.1/`). Never regex the raw string: the parser already normalizes `http://2130706433/`, `http://0x7f000001/`, `http://0177.0.0.1/` and `http://127.1/` to `127.0.0.1`, and each of those slips past a string match for `127.0.0.1`.
3. **Resolve the name yourself and check every returned address** (A and AAAA) against the blocked ranges. A name that resolves to a private address is the common bypass (`localtest.me`, an attacker's `A 127.0.0.1` record). Resolution that fails, times out or returns nothing is a refusal.
4. **Block, as a minimum:** `0.0.0.0/8`, `10/8`, `100.64/10` (carrier NAT, also used for Alibaba metadata `100.100.100.200`), `127/8`, `169.254/16` (cloud metadata `169.254.169.254` on AWS, GCP and Azure), `172.16/12`, `192.0.0.0/24`, `192.168/16`, `198.18/15`, `224/4` and `240/4`; IPv6 `::`, `::1`, `fc00::/7` (includes AWS `fd00:ec2::254`), `fe80::/10`, `ff00::/8`, `64:ff9b::/96`. **IPv4-mapped IPv6** (`::ffff:127.0.0.1`, written by the URL parser as `[::ffff:7f00:1]`) must be unmapped before checking, or tested with a library that does it (Node `net.BlockList`, Python `ipaddress` with `ipv4_mapped`, Go `netip.Addr.Unmap`).
5. **Connect to the address you validated.** Resolving once to check and again to connect lets a DNS answer change in between (rebinding). Pin the checked IP in the connection (a custom `lookup`/dispatcher, or request the IP with the original `Host` header and SNI). When the HTTP client cannot pin, say so in the report: it is a residual risk, not a solved problem.
6. **Do not follow redirects automatically.** Set redirect handling to manual, cap hops (3 to 5), and run steps 2 to 5 on every `Location`, including a redirect from a public host to `http://169.254.169.254/`.
7. **Bound the response:** connect and total timeouts (5 to 10 s), maximum bytes read while streaming (not after buffering), content type check, and no `file://`, `gopher://`, `ftp://` or `data:` support left on in the client library.
8. **Do not echo the fetched body or its error text** to the caller unless the feature requires it; error differences (connection refused vs timeout vs 200) turn the endpoint into a port scanner. Return one generic failure.

Backstop outside the code: egress rules or a proxy that cannot reach internal ranges, and IMDSv2 (hop limit 1) on AWS. Name them in the report; they do not replace the checks above.

For a webhook feature the same rules apply at registration time and again at delivery time, because DNS changes in between. Sign deliveries (HMAC over the raw body plus timestamp) so receivers can verify them.

## File paths

The bug class: user text becomes part of a filesystem path.

- **Prefer not to use user text as a path at all.** Store uploads under a generated id (UUID) and keep the original name as metadata. When the feature really is "path inside a folder", use the steps below.
- **Resolve, then compare with a separator.** `resolved = path.resolve(base, userPath)`, then require `resolved.startsWith(base + path.sep)` (or the equivalent `Path.relative_to`, `filepath.Rel` check). A bare `startsWith(base)` accepts the sibling `/uploads/alice2` for base `/uploads/alice`.
- **Decode once.** Web frameworks usually decode `%2e%2e%2f` before your handler. Decoding again yourself turns `%252e%252e%252f` into traversal. Check the form that reaches the filesystem call.
- **Reject NUL bytes** (`%00`), absolute paths and drive letters, and treat both `/` and `\` as separators on Windows. `path.join(base, '/etc/passwd')` stays inside `base` but `path.resolve(base, '/etc/passwd')` does not, so know which you call.
- **Ownership is part of the path:** the base is the session user's folder, never a user-supplied id. A traversal that only reaches another user's folder is an IDOR.
- **Symlinks:** if users can upload archives or create links, compare `realpath` of the target with `realpath` of the base, and extract archives entry by entry checking each resolved name (zip slip).
- **Downloads:** send `Content-Disposition: attachment` with a sanitized name (no CR/LF or quotes), `X-Content-Type-Options: nosniff`, and a content type you chose from the stored record, not from the extension in the request.

## Uploads

- **Limit size while streaming** and reject early on `Content-Length`; limit file count and total per user.
- **Decide type from the bytes** (magic number) against an allowlist; the filename extension and `Content-Type` header are attacker input. Re-encode images (resize or convert) to drop embedded payloads and metadata such as GPS.
- **SVG, HTML and PDF are active content**: serve inline only from a separate cookieless domain, or as attachments.
- **Store outside the web root**, on a path built from a generated name, with no execute permission. Serve through an authorized handler or short-lived signed URLs.
- **Archives and documents:** cap decompressed size and entry count (zip bombs), refuse nested archives, and parse untrusted documents in a sandboxed worker with a time limit.
- **Antivirus scanning** is a business decision for user-to-user sharing; mention it, do not bolt it on unasked.

## What to test

- SSRF: loopback, metadata, private ranges, decimal/hex/octal forms, IPv4-mapped IPv6, a name resolving to loopback, a redirect to an internal host and a non-http scheme are each refused with no request made; a normal external URL still works. Stub the HTTP client and the resolver so the test is offline and records what was requested.
- Paths: raw and encoded `..`, an absolute path, a sibling folder that shares a prefix, a NUL byte and another user's session each return nothing; the owner's nested file still downloads.
