# Logs, metrics, traces

Rule of thumb for every signal: it must detect a problem, localize it, or explain it. If it does none, do not emit it; telemetry is billed per byte and per series.

## Logs

- **Structure.** One JSON object per line on stdout; the platform ships it. Stable keys, UTC ISO-8601 `ts`, `level`, an event name (`request`, `payment.declined`) instead of prose, `service`, `version`.
- **The request line.** Emit it once, on response `finish`, so status and duration are known: `request_id`, `method`, `route` (template), `status`, `duration_ms`, `error_code`, `user_id` or tenant id, `trace_id`, `span_id`. A line written at request start cannot carry status; a line per layer multiplies volume and splits one request across searches.
- **Correlation.** Accept an incoming `x-request-id` only if it is short and matches `[\w.-]{1,128}` (it is attacker-controlled text that ends up in logs); otherwise generate one. Echo it as a response header so a customer can quote it. Put the W3C `traceparent` ids in every line so logs jump to traces. Pass the id to outgoing calls and queue messages.
- **Levels.** 5xx and unexpected exceptions are `error`, once, at the boundary that handles them, with type and stack. Client mistakes (400, 401, 404, a card decline) are `info` or `warn`: alerting on them pages you for customers' typos. Debug logging stays off in production by default and is switchable at runtime.
- **Reason codes beat messages.** Third-party error text is unbounded, changes between versions, and often echoes request data (card numbers, emails, SQL parameters). Map to your own short enum; keep the vendor code in a field.
- **Never block the request on the sink.** A slow stdout pipe or log agent must not stall handlers: buffer with a bound and drop debug first. Required audit records are the exception and get their own durable path.
- **Volume.** At high traffic, sample successful request lines (1 in N) but keep every error and every slow request. Never log inside tight loops; log the aggregate.

## Redaction

- Deny by key at the logger (`authorization`, `cookie`, `set-cookie`, `password`, `token`, `secret`, `api_key`, `card`, `cvc`, `cvv`, `ssn`, `email`, `phone`) and by value pattern (13-19 digit runs passing a Luhn check, `Bearer ...`, `sk_live_...`, JWT-shaped strings). Do both: keys miss secrets in free text, patterns miss unlabeled ones.
- Headers and bodies are allow-listed fields, never dumped objects. `JSON.stringify(req.body)` and `console.log(req.headers)` are the usual leaks; also check URLs (tokens in query strings) and exception messages.
- Show enough to correlate without exposing: last four digits, a hash of an email with a per-environment salt, a customer id.
- Test the redaction: fire a request containing a known fake card number and API key and grep every output stream for them. Telemetry reaches vendors and retention far longer than the database does, so treat a leak there as a data incident.

## Metrics

- **Types.** Counter (only rises; name ends `_total`), gauge (queue depth, pool in use), histogram (durations, sizes). Base units: seconds, bytes, ratios 0-1. Name `http_server_request_duration_seconds`, not `latency_ms_avg`.
- **RED for every request path:** rate and errors from a counter by `method, route, status` (or status class `2xx/4xx/5xx`), duration from a histogram by `method, route`. Percentiles come from histograms and are aggregated from buckets, never averaged across instances. Place a bucket boundary at each latency SLO threshold so the SLI is exact.
- **USE for every resource:** utilization, saturation (the waiting: pool wait time, run-queue, throttled CPU), errors. Queue health is oldest-item age first, depth second: depth is fine when drain is fast.
- **Business counters** where failure is invisible to HTTP: `payments_total{outcome}`, `jobs_failed_total{job,reason}`. Reasons must be enumerable.
- **Cardinality budget.** Series count for a metric is the product of its label value counts. Keep labels to sets you can list at deploy time: method, route template, status, outcome, region. Keep one metric under about a thousand series; a hundred thousand is a bill and an outage of the metrics backend. Ids, emails, raw paths, query strings, error messages and exception text never go in labels. Unmatched routes collapse into one `route="unmatched"` so scanners cannot mint series.
- **Exemplars** attach a trace id to a histogram bucket, which is the link from a slow bucket to an example trace.

## Traces (OpenTelemetry)

- **Setup.** Use the SDK and auto-instrumentation for the language; load the instrumentation before application code (Node: `--import ./instrumentation.js`). Set `service.name`, `service.version`, `deployment.environment.name`. Check package names and versions against the registry before adding them (OTel packages move fast and have been renamed).
- **Span names** are low-cardinality `{verb} {object}`: server spans `GET /payments/:id`, DB spans `SELECT payments`, custom `charge card`. The id, the SQL text with values, and the outcome go in attributes, never in the name.
- **Kind** matters for service maps: SERVER for inbound, CLIENT for outbound calls, PRODUCER/CONSUMER for queues, INTERNAL otherwise.
- **Status.** Set ERROR for server 5xx and for operations that failed; a 4xx on a server span stays unset. Do not mark every decline as an error or the error rate loses meaning.
- **Attributes** use semantic-convention names (`http.request.method`, `http.route`, `http.response.status_code`, `error.type`) so vendor UIs and dashboards work without mapping. Look names up in the released conventions for your SDK's version instead of recalling them: they were renamed repeatedly (`http.method` became `http.request.method`; database attributes changed again recently). Pick the closest released group before inventing a key. Custom attributes get a namespace (`app.payment.outcome`). Attribute values may be high-cardinality; they are not indexed as metric labels. Keep PII out.
- **Granularity.** Span the I/O boundaries (inbound request, DB, HTTP, queue, cache) and the few business steps worth timing, not every function. A trace with 400 spans costs money and hides the slow one.
- **Context propagation.** Inject and extract `traceparent` across HTTP, queues and scheduled jobs; a trace that stops at the queue hides the consumer half of the failure. For fan-out or batch consumers, use span links.
- **Exceptions.** Record them as correlated log records (trace and span id attached) rather than relying on span events, which OpenTelemetry is moving away from; confirm the current guidance in the docs for your SDK version.
- **Sampling.** Head sampling decides before the outcome is known and drops the failures you most want. Export all spans from the SDK to a Collector and tail-sample there: keep errors, slow traces and a small random share. The SDK's default honours the caller's sampled flag, so set the sampler explicitly if outsiders must not switch your tracing off with a header.

## Verify

Run the service (stop it afterwards by its own PID or job, `kill $!` or `kill %1`; never by name with `taskkill /IM node.exe`, `Stop-Process -Name node` or `pkill node`, which kill every Node process on the machine, the user's editor tooling included), drive one success, one client error, one upstream failure and one 5xx. Read the log lines, `/metrics` and (if enabled) the exported spans. Confirm: one request line each, ids match across log, trace and response header, reason code present, no secret in any stream, label values bounded after a loop of 100 different users and ids.
