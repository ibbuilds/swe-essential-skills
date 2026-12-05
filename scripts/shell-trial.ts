// Run eval cases that need a shell, with and without this plugin, through headless `claude -p`.
//
// `claude plugin eval` refuses to grant Bash where it has no OS sandbox (native Windows).
// This script runs the same case format on your machine instead, as you, in a temporary
// directory built by the case's scaffold. Only run cases you wrote.
//
// Usage: node scripts/shell-trial.ts <case-glob> [--runs N] [--arms with,without]
//                                    [--model M] [--budget USD] [--judge-model M] [--clean-home]
//
// Differences from `claude plugin eval`, so read results with care:
// - Only project settings load (`--setting-sources project`); plugins and MCP servers from your
//   settings do not. With --clean-home, `claude` also runs against a temporary config directory
//   that holds only your credentials, so nothing from your user config directory can load.
// - Both arms load scripts/trial-guard.ts as a PreToolUse hook: commands that kill processes by name
//   (which would end the user's own programs) are refused, and the agent is told to stop by PID.
// - Graders supported: regex, tool_used, file_exists, llm, command. LLM graders get one judge vote.
//   `command` runs `run:` with bash in the workdir (CASE_DIR = the case folder); exit 0 passes.
// - `focus: trace` gives the judge a condensed transcript: each tool call, and the first
//   lines of each result, in order.
//
// Results: evals-shell/results/<timestamp>/summary.json, one transcript per run, and one JSON line per run on stdout.
import { spawnSync } from "node:child_process";
import { closeSync, copyFileSync, existsSync, globSync, mkdirSync, mkdtempSync, openSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import { homedir, tmpdir } from "node:os";
import { delimiter, isAbsolute, join, relative, resolve } from "node:path";
import { parseArgs } from "node:util";
import { parseFrontmatter } from "./lint.ts";

const ROOT = resolve(import.meta.dirname, "..");

// Trial folders must sit outside the plugin: Claude Code refuses writes inside a loaded --plugin-dir,
// which would fail every edit in the with arm only. Claude Code can point TMP into the repo, so fall back.
// The current arm loads a second plugin folder (--current), which must be avoided the same way.
const pluginRoots: string[] = [ROOT];
export function trialBase(tmp: string = tmpdir(), root: string | string[] = pluginRoots): string {
  const roots = Array.isArray(root) ? root : [root];
  const inside = roots.some((dir) => {
    const rel = relative(dir, tmp);
    return rel === "" || (!rel.startsWith("..") && !isAbsolute(rel));
  });
  if (!inside) return tmp;
  return process.platform === "win32" ? join(homedir(), "AppData", "Local", "Temp") : "/tmp";
}
const CASES = join(ROOT, "evals-shell");

// Both arms refuse by-name process kills, which would end the user's own programs (scripts/trial-guard.ts).
export const GUARD_SETTINGS = {
  hooks: {
    PreToolUse: [
      { matcher: "Bash|PowerShell", hooks: [{ type: "command", command: `node "${join(ROOT, "scripts", "trial-guard.ts").replaceAll("\\", "/")}"` }] },
    ],
  },
};
const RESULTS = join(CASES, "results");
const QUOTA_FILE = join(trialBase(), "claude-five-hour.json");

const USAGE = `Usage: node scripts/shell-trial.ts <case-glob> [options]

Options:
  --runs N            runs per case and arm (default 1)
  --arms A,B          arms to run: with, without, current (default with,without)
  --current DIR       plugin folder for the current arm: a released copy of this plugin,
                      so one trial compares no plugin, the release and this candidate
  --model M           agent model (default opus)
  --judge-model M     judge model for llm graders (default haiku)
  --budget USD        max USD per agent run (default 2)
  --clean-home        run claude against a temporary config dir holding only your
                      credentials, so your user CLAUDE.md, rules and settings never load
  --pause-at F        when the 5-hour usage window reaches this fraction, wait for it to
                      reset before the next run (default 0.85); a rejected run stops the trial
                      with exit code 3. The latest reading goes to <tmp>/claude-five-hour.json
                      Before each run, usage is also spread over the window: the allowance grows
                      from 10% at the window start to F at its end, and the run waits until then
  --burst             skip the spreading; pause only at --pause-at
  -h, --help          show this help`;

type Fields = Record<string, unknown>;
export type Event = { type?: string; message?: { content?: unknown }; result?: string; [key: string]: unknown };
type Block = { type?: string; name?: string; input?: unknown; text?: string; content?: unknown };

export type Metrics = {
  costUsd: number | null;
  inputTokens: number | null;
  outputTokens: number | null;
  cacheReadTokens: number | null;
  cacheCreationTokens: number | null;
  turns: number | null;
};

// JSON the way Python's json.dumps writes it, so graders and judge input match the Python tool.
export function dumps(value: unknown, options: { compact?: boolean; ascii?: boolean } = {}): string {
  const sep = options.compact ? [",", ":"] : [", ", ": "];
  const quoteString = (text: string): string => {
    const json = JSON.stringify(text);
    return options.ascii ? json.replace(/[\u0080-￿]/g, (c) => `\\u${c.charCodeAt(0).toString(16).padStart(4, "0")}`) : json;
  };
  const walk = (v: unknown): string => {
    if (typeof v === "string") return quoteString(v);
    if (Array.isArray(v)) return `[${v.map(walk).join(sep[0])}]`;
    if (v !== null && typeof v === "object") {
      return `{${Object.entries(v).map(([k, x]) => `${quoteString(k)}${sep[1]}${walk(x)}`).join(sep[0])}}`;
    }
    return JSON.stringify(v) ?? "null";
  };
  return walk(value);
}

export function frontmatter(path: string): [Fields, string] {
  const [fields, , body] = parseFrontmatter(readFileSync(path, "utf8").replace(/\r\n/g, "\n"));
  return [fields, body.trim()];
}

function fail(message: string): never {
  console.error(message);
  process.exit(1);
}

export function findBash(): string {
  const configured = process.env["SHELL_TRIAL_BASH"];
  let bash = configured || undefined;
  if (!bash) {
    for (const dir of (process.env["PATH"] ?? "").split(delimiter).filter(Boolean)) {
      const found = ["bash.exe", "bash"].map((name) => join(dir, name)).find((candidate) => existsSync(candidate));
      if (found) {
        bash = found;
        break;
      }
    }
  }
  if (!bash || bash.toLowerCase().includes("system32")) fail("Git Bash not found; set SHELL_TRIAL_BASH to its bash.exe");
  return bash;
}

/** Shell-style name matching (`*`, `?`, `[seq]`), case-insensitive on Windows like Python's fnmatch. */
export function fnmatch(name: string, pattern: string): boolean {
  let source = "";
  for (let i = 0; i < pattern.length; i += 1) {
    const c = pattern[i]!;
    if (c === "*") source += ".*";
    else if (c === "?") source += ".";
    else if (c === "[") {
      const close = pattern.indexOf("]", i + 2);
      if (close === -1) source += "\\[";
      else {
        let set = pattern.slice(i + 1, close).replace(/\\/g, "\\\\");
        if (set.startsWith("!")) set = `^${set.slice(1)}`;
        source += `[${set}]`;
        i = close;
      }
    } else source += c.replace(/[.+^${}()|\\/]/g, "\\$&");
  }
  return new RegExp(`^${source}$`, process.platform === "win32" ? "is" : "s").test(name);
}

export function runScaffold(caseDir: string, workdir: string): void {
  const script = join(caseDir, "scaffold.sh");
  if (!existsSync(script)) return;
  const proc = spawnSync(findBash(), [script], { cwd: workdir, encoding: "utf8" });
  if (proc.status !== 0) throw new Error(`scaffold failed (${proc.status ?? proc.error?.message}): ${proc.stderr}`);
}

// A config directory that holds only the credentials, so the author's user CLAUDE.md, rules and settings cannot load.
export type CleanHome = { env: Record<string, string>; close: () => void };

/** Deletes config copies (with credentials) that a killed trial left behind; no trial runs this long. */
export function sweepStaleConfigs(base: string, now = Date.now(), maxAgeMs = 12 * 60 * 60 * 1000): string[] {
  const removed: string[] = [];
  for (const name of readdirSync(base)) {
    if (!name.startsWith("shell-trial-config-")) continue;
    const dir = join(base, name);
    try {
      if (now - statSync(dir).mtimeMs < maxAgeMs) continue;
      rmSync(dir, { recursive: true, force: true });
      removed.push(name);
    } catch {
      continue;
    }
  }
  return removed;
}

export function makeCleanHome(): CleanHome {
  const source = process.env["CLAUDE_CONFIG_DIR"] || join(homedir(), ".claude");
  const credentials = join(source, ".credentials.json");
  sweepStaleConfigs(trialBase());
  const dir = mkdtempSync(join(trialBase(), "shell-trial-config-"));
  const copy = join(dir, ".credentials.json");
  let original = "";
  if (existsSync(credentials)) {
    original = readFileSync(credentials, "utf8");
    copyFileSync(credentials, copy);
  } else if (!process.env["ANTHROPIC_API_KEY"] && !process.env["CLAUDE_CODE_OAUTH_TOKEN"]) {
    rmSync(dir, { recursive: true, force: true });
    fail(`--clean-home needs file-based credentials (${credentials}) or ANTHROPIC_API_KEY; macOS Keychain logins are not supported`);
  }
  return {
    env: { CLAUDE_CONFIG_DIR: dir },
    close: () => {
      // A token refresh inside the temporary copy rotates the refresh token; carry it back so the real login stays valid.
      try {
        if (original && existsSync(copy) && readFileSync(credentials, "utf8") === original) {
          const refreshed = readFileSync(copy, "utf8");
          if (refreshed !== original) writeFileSync(credentials, refreshed, "utf8");
        }
      } finally {
        rmSync(dir, { recursive: true, force: true });
      }
    },
  };
}

function parseEvents(stdout: string): Event[] {
  const events: Event[] = [];
  for (const line of stdout.split(/\r?\n/)) {
    try {
      const parsed: unknown = JSON.parse(line);
      if (parsed !== null && typeof parsed === "object" && !Array.isArray(parsed)) events.push(parsed as Event);
    } catch {
      continue;
    }
  }
  return events;
}

type AgentRun = { events: Event[]; wallSeconds: number; error: string | null };

type TrialOptions = { model: string; judgeModel: string; budget: number; env: Record<string, string>; currentDir?: string };

/** The plugin folder an arm loads: this checkout for with, the --current folder for current, none for without. */
export function pluginDirFor(arm: string, currentDir?: string, root: string = ROOT): string | null {
  if (arm === "with") return root;
  if (arm === "current") {
    if (!currentDir) throw new Error("the current arm needs --current <plugin folder>");
    return resolve(currentDir);
  }
  if (arm === "without") return null;
  throw new Error(`unknown arm ${arm}: use with, without or current`);
}

function runClaude(prompt: string, meta: Fields, workdir: string, arm: string, options: TrialOptions, tracePath: string): AgentRun {
  const allowed = (Array.isArray(meta["allowed_tools"]) ? meta["allowed_tools"] : []) as string[];
  const tools = [...new Set([...allowed, "Bash", "PowerShell"])];
  const args = [
    "-p", prompt,
    "--output-format", "stream-json", "--verbose",
    "--no-session-persistence", "--setting-sources", "project", "--strict-mcp-config",
    "--max-turns", String(meta["max_turns"] ?? 30),
    "--max-budget-usd", String(options.budget),
    "--allowedTools", tools.join(","),
    "--model", options.model,
  ];
  const pluginDir = pluginDirFor(arm, options.currentDir);
  if (pluginDir) args.push("--plugin-dir", pluginDir);
  args.push("--settings", JSON.stringify(GUARD_SETTINGS));
  const started = Date.now();
  // Stream the events to disk as they arrive: if the run still kills this process, the trace up to that point survives.
  // stderr goes to a file too: with a pipe, spawnSync waits until every process holding it exits, so a server the
  // agent left running in the background would hang the trial past its timeout.
  const out = openSync(tracePath, "w");
  const errPath = `${tracePath}.stderr`;
  const err = openSync(errPath, "w");
  let proc: ReturnType<typeof spawnSync>;
  try {
    proc = spawnSync("claude", args, {
      cwd: workdir,
      encoding: "utf8",
      stdio: ["ignore", out, err],
      timeout: Number(meta["timeout_seconds"] ?? 600) * 1000,
      maxBuffer: 1 << 30,
      env: { ...process.env, ...options.env },
    });
  } finally {
    closeSync(out);
    closeSync(err);
  }
  const stderr = readFileSync(errPath, "utf8");
  rmSync(errPath, { force: true });
  const wallSeconds = (Date.now() - started) / 1000;
  const events = parseEvents(readFileSync(tracePath, "utf8"));
  let error: string | null = null;
  if (proc.error) error = proc.error.message;
  else if (!events.some((event) => event.type === "result")) error = `no result event (exit ${proc.status}): ${stderr.trim().slice(0, 300)}`;
  else error = fiveHour(events)?.status === "rejected" ? "rate limited: 5-hour window" : noModelCall(events) ?? deniedTools(events);
  return { events, wallSeconds, error };
}

export type Quota = { utilization: number; resetsAt: number; status: string };

// The 5-hour usage window as the last rate_limit_event of a run reports it.
export function fiveHour(events: Event[]): Quota | null {
  let quota: Quota | null = null;
  for (const event of events) {
    if (event.type !== "rate_limit_event") continue;
    const info = (event as { rate_limit_info?: { status?: string; resetsAt?: number; rateLimitType?: string; unifiedWindows?: { five_hour?: { utilization?: number; resetsAt?: number; status?: string } } } }).rate_limit_info;
    const window = info?.unifiedWindows?.five_hour;
    if (window) quota = { utilization: window.utilization ?? 0, resetsAt: window.resetsAt ?? 0, status: window.status ?? "allowed" };
    else if (info?.rateLimitType === "five_hour") quota = { utilization: info.status === "rejected" ? 1 : 0, resetsAt: info.resetsAt ?? 0, status: info.status ?? "allowed" };
  }
  return quota;
}

const WINDOW_SECONDS = 5 * 60 * 60;

/**
 * When to start the next run so usage spreads across the 5-hour window instead of exhausting it early:
 * the allowance grows from 10% at the window start to pauseAt at its end. Returns null to start now.
 */
export function spreadUntil(quota: Quota, pauseAt: number, nowSeconds: number = Date.now() / 1000, spread = true): number | null {
  if (quota.resetsAt <= nowSeconds) return null;
  if (quota.utilization >= pauseAt) return quota.resetsAt + 60;
  if (!spread) return null;
  const elapsed = Math.min(1, Math.max(0, 1 - (quota.resetsAt - nowSeconds) / WINDOW_SECONDS));
  if (quota.utilization <= Math.min(pauseAt, 0.1 + pauseAt * elapsed)) return null;
  const neededElapsed = (quota.utilization - 0.1) / pauseAt;
  return Math.ceil(quota.resetsAt - WINDOW_SECONDS * (1 - neededElapsed));
}

function readQuota(): Quota | null {
  try {
    return JSON.parse(readFileSync(QUOTA_FILE, "utf8")) as Quota;
  } catch {
    return null;
  }
}

function waitForWindow(pauseAt: number, spread: boolean): void {
  const quota = readQuota();
  const until = quota && spreadUntil(quota, pauseAt, Date.now() / 1000, spread);
  if (!until || !quota) return;
  console.error(`5-hour window at ${Math.round(quota.utilization * 100)}%; waiting until ${new Date(until * 1000).toISOString()} to spread usage.`);
  sleepUntil(until);
}

function sleepUntil(epochSeconds: number): void {
  const ms = epochSeconds * 1000 - Date.now();
  if (ms > 0) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
}

// A refused allowed tool means the harness, not the skill, decided the run: mark it invalid.
export function deniedTools(events: Event[]): string | null {
  const result = events.find((event) => event.type === "result") as { permission_denials?: { tool_name?: string }[] } | undefined;
  const names = [...new Set((result?.permission_denials ?? []).map((denial) => denial.tool_name ?? "?"))];
  return names.length ? `permission denied: ${names.join(", ")}` : null;
}

export function toolCalls(events: Event[]): Block[] {
  const calls: Block[] = [];
  for (const event of events) {
    const content = event.message?.content;
    if (event.type !== "assistant" || !Array.isArray(content)) continue;
    for (const block of content as Block[]) if (block && block.type === "tool_use") calls.push(block);
  }
  return calls;
}

export function traceText(events: Event[]): string {
  return events.map((event) => JSON.stringify(event)).join("\n");
}

export function condensed(events: Event[]): string {
  const lines: string[] = [];
  for (const event of events) {
    const content = event.message?.content;
    if (!Array.isArray(content)) continue;
    for (const block of content as Block[]) {
      if (block.type === "tool_use") {
        lines.push(`CALL ${block.name}: ${dumps(block.input).slice(0, 600)}`);
      } else if (block.type === "tool_result") {
        let body: unknown = block.content;
        if (Array.isArray(body)) body = body.map((part) => (part && typeof part === "object" ? ((part as Block).text ?? "") : "")).join(" ");
        const text = body === null || body === undefined ? "None" : String(body);
        lines.push(`RESULT: ${text.split(/\r\n|\r|\n/).slice(0, 15).join("\n  ").slice(0, 1200)}`);
      } else if (block.type === "text" && event.type === "assistant") {
        lines.push(`SAYS: ${(block.text ?? "").slice(0, 800)}`);
      }
    }
  }
  return lines.join("\n");
}

export function lastMessage(events: Event[]): string {
  for (const event of [...events].reverse()) if (event.type === "result") return event.result || "";
  return "";
}

/** A run that produced no output tokens at zero cost never reached the model (exhausted window, refused login). */
export function noModelCall(events: Event[]): string | null {
  const { costUsd, outputTokens } = metricsOf(events);
  return costUsd === 0 && !outputTokens ? "no model call" : null;
}

/** Cost, token and turn counts from the final `result` event of a stream-json run. */
export function metricsOf(events: Event[]): Metrics {
  const result = [...events].reverse().find((event) => event.type === "result");
  const usage = (result?.["usage"] ?? {}) as Record<string, unknown>;
  const num = (value: unknown): number | null => (typeof value === "number" ? value : null);
  return {
    costUsd: num(result?.["total_cost_usd"]),
    inputTokens: num(usage["input_tokens"]),
    outputTokens: num(usage["output_tokens"]),
    cacheReadTokens: num(usage["cache_read_input_tokens"]),
    cacheCreationTokens: num(usage["cache_creation_input_tokens"]),
    turns: num(result?.["num_turns"]),
  };
}

function targetText(target: unknown, events: Event[], workdir: string): string {
  if (target !== null && typeof target === "object" && (target as Fields)["source"] === "file") {
    const path = join(workdir, String((target as Fields)["path"]));
    return existsSync(path) && statSync(path).isFile() ? readFileSync(path, "utf8") : "";
  }
  if (target === "trace") return traceText(events);
  return lastMessage(events);
}

type Judgement = { pass: boolean; costUsd: number; detail?: string };

function judge(criteria: string, evidence: string, model: string, env: Record<string, string>): Judgement {
  const prompt =
    "You grade an AI coding agent's run. Apply the criteria strictly to the evidence. " +
    "Answer with one word on the last line: PASS or FAIL.\n\n" +
    `<criteria>\n${criteria}\n</criteria>\n\n<evidence>\n${evidence.slice(-60000)}\n</evidence>`;
  const proc = spawnSync(
    "claude",
    ["-p", "--model", model, "--no-session-persistence", "--setting-sources", "project", "--strict-mcp-config", "--max-turns", "1", "--output-format", "json"],
    { input: prompt, encoding: "utf8", timeout: 180_000, maxBuffer: 1 << 28, env: { ...process.env, ...env } },
  );
  let text = proc.stdout ?? "";
  let costUsd = 0;
  try {
    const parsed = JSON.parse(text) as { result?: unknown; total_cost_usd?: unknown };
    text = typeof parsed.result === "string" ? parsed.result : "";
    if (typeof parsed.total_cost_usd === "number") costUsd = parsed.total_cost_usd;
  } catch {
    // not JSON: grade the raw output
  }
  const words = text.match(/\b(PASS|FAIL)\b/g);
  return { pass: !!words && words[words.length - 1] === "PASS", costUsd };
}

/** The tail of a failing command grader's output: its FAIL line usually comes last. */
export function failureDetail(output: string, spawnError?: string): string {
  const text = output.trim() || spawnError || "no output";
  return text.length > 400 ? `…${text.slice(-400)}` : text;
}

function grade(grader: string, events: Event[], workdir: string, judgeModel: string, env: Record<string, string>): Judgement {
  const [fields, body] = frontmatter(grader);
  const kind = fields["type"];
  const plain = (pass: boolean): Judgement => ({ pass, costUsd: 0 });
  if (kind === "regex") {
    const text = targetText(fields["target"] ?? "last_message", events, workdir);
    const flags = String(fields["flags"] ?? "").includes("i") ? "im" : "m";
    const found = new RegExp(String(fields["pattern"]), flags).test(text);
    return plain(fields["match"] === "not_contains" ? !found : found);
  }
  if (kind === "tool_used") {
    const pattern = new RegExp(String(fields["input_match"] ?? ""));
    const hits = toolCalls(events).filter((call) => call.name === fields["tool"] && pattern.test(dumps(call.input, { compact: true, ascii: true }))).length;
    return plain(Number(fields["min"] ?? 1) <= hits && hits <= Number(fields["max"] ?? 1e9));
  }
  if (kind === "file_exists") {
    const exists = globSync(String(fields["path"]), { cwd: workdir }).length > 0;
    return plain(fields["exists"] === false ? !exists : exists);
  }
  if (kind === "llm") {
    const focus = fields["focus"] ?? "last_message";
    const evidence = focus === "trace" ? condensed(events) : targetText(focus, events, workdir);
    return judge(body, evidence, judgeModel, env);
  }
  if (kind === "command") {
    const caseDir = resolve(grader, "..", "..").replace(/\\/g, "/");
    const proc = spawnSync(findBash(), ["-c", String(fields["run"])], {
      cwd: workdir,
      encoding: "utf8",
      timeout: 300_000,
      env: { ...process.env, CASE_DIR: caseDir },
    });
    if (proc.status === 0) return plain(true);
    return { pass: false, costUsd: 0, detail: failureDetail(`${proc.stdout ?? ""}${proc.stderr ?? ""}`, proc.error?.message) };
  }
  throw new Error(`${grader}: unsupported grader type ${String(kind)}`);
}

function timestamp(date: Date): string {
  const pad = (n: number): string => String(n).padStart(2, "0");
  return `${date.getFullYear()}${pad(date.getMonth() + 1)}${pad(date.getDate())}T${pad(date.getHours())}${pad(date.getMinutes())}${pad(date.getSeconds())}`;
}

export type Row = {
  case: string;
  arm: string;
  run: number;
  model: string;
  score: number;
  cost: number | null;
  judgeCost: number;
  inputTokens: number | null;
  outputTokens: number | null;
  cacheReadTokens: number | null;
  cacheCreationTokens: number | null;
  turns: number | null;
  wallSeconds: number;
  cleanHome: boolean;
  fiveHour: number | null;
  error: string | null;
  startedAt: string;
  graders: Record<string, boolean>;
  /** Last lines a failing command grader printed, so a failure can be read after the workdir is gone. */
  graderNotes?: Record<string, string>;
};

function main(argv: string[]): number {
  let parsed;
  try {
    parsed = parseArgs({
      args: argv,
      allowPositionals: true,
      options: {
        runs: { type: "string", default: "1" },
        arms: { type: "string", default: "with,without" },
        model: { type: "string", default: "opus" },
        "judge-model": { type: "string", default: "haiku" },
        budget: { type: "string", default: "2" },
        "clean-home": { type: "boolean", default: false },
        "pause-at": { type: "string", default: "0.85" },
        burst: { type: "boolean", default: false },
        current: { type: "string" },
        help: { type: "boolean", short: "h", default: false },
      },
    });
  } catch (error) {
    console.error(`${(error as Error).message}\n\n${USAGE}`);
    return 2;
  }
  const { values, positionals } = parsed;
  if (values.help) {
    console.log(USAGE);
    return 0;
  }
  const caseGlob = positionals[0];
  const runs = Number(values.runs);
  const budget = Number(values.budget);
  const pauseAt = Number(values["pause-at"]);
  if (!caseGlob || positionals.length > 1 || !Number.isInteger(runs) || runs < 1 || !Number.isFinite(budget) || !(pauseAt > 0 && pauseAt <= 1)) {
    console.error(USAGE);
    return 2;
  }
  const arms = values.arms.split(",");
  try {
    for (const arm of arms) pluginDirFor(arm, values.current);
    if (values.current) {
      const current = resolve(values.current);
      if (current === ROOT) throw new Error("--current must be the released plugin's own checkout, not this one");
      if (!existsSync(join(current, ".claude-plugin", "plugin.json"))) throw new Error(`--current has no .claude-plugin/plugin.json: ${current}`);
      pluginRoots.push(current);
    }
  } catch (error) {
    console.error(`${(error as Error).message}

${USAGE}`);
    return 2;
  }

  const cases = readdirSync(CASES)
    .sort()
    .filter((name) => name !== "results" && statSync(join(CASES, name)).isDirectory() && fnmatch(name, caseGlob));
  if (cases.length === 0) fail(`no case in ${CASES} matches ${caseGlob}`);

  // Trials started in the same second (parallel lanes) must not share a folder and overwrite each other's summary.
  mkdirSync(RESULTS, { recursive: true });
  const stamp = timestamp(new Date());
  let outDir = join(RESULTS, stamp);
  try {
    mkdirSync(outDir);
  } catch {
    outDir = mkdtempSync(join(RESULTS, `${stamp}-`));
  }
  const cleanHome = values["clean-home"] ? makeCleanHome() : null;
  const options: TrialOptions = { model: values.model, judgeModel: values["judge-model"], budget, env: cleanHome?.env ?? {}, currentDir: values.current };
  const summary: Row[] = [];
  let stopped = false;
  try {
    outer: for (const name of cases) {
      const caseDir = join(CASES, name);
      const [meta, prompt] = frontmatter(join(caseDir, "prompt.md"));
      const gradersDir = join(caseDir, "graders");
      const graders = existsSync(gradersDir) ? readdirSync(gradersDir).sort().filter((file) => file.endsWith(".md")) : [];
      for (const arm of arms) {
        for (let run = 1; run <= runs; run += 1) {
          waitForWindow(pauseAt, !values.burst);
          const workdir = mkdtempSync(join(trialBase(), "shell-trial-"));
          const startedAt = new Date().toISOString();
          let agent: AgentRun;
          const verdicts: Record<string, boolean> = {};
          const notes: Record<string, string> = {};
          let judgeCost = 0;
          try {
            runScaffold(caseDir, workdir);
            agent = runClaude(prompt, meta, workdir, arm, options, join(outDir, `${name}-${arm}-${run}.jsonl`));
            writeFileSync(join(outDir, `${name}-${arm}-${run}.jsonl`), traceText(agent.events), "utf8");
            for (const file of graders) {
              const verdict = grade(join(gradersDir, file), agent.events, workdir, options.judgeModel, options.env);
              verdicts[file.slice(0, -".md".length)] = verdict.pass;
              if (verdict.detail) notes[file.slice(0, -".md".length)] = verdict.detail;
              judgeCost += verdict.costUsd;
            }
          } finally {
            // A process the run left behind (a benchmark, a dev server) can still hold the folder on Windows;
            // a leftover temp folder must not discard the run's result.
            try {
              rmSync(workdir, { recursive: true, force: true, maxRetries: 5, retryDelay: 1000 });
            } catch (error) {
              console.error(`could not remove ${workdir}: ${(error as Error).message}`);
            }
          }
          const quota = fiveHour(agent.events);
          if (quota) writeFileSync(QUOTA_FILE, JSON.stringify({ ...quota, at: new Date().toISOString() }), "utf8");
          const verdictList = Object.values(verdicts);
          const metrics = metricsOf(agent.events);
          const row: Row = {
            case: name,
            arm,
            run,
            model: options.model,
            score: verdictList.length ? verdictList.filter(Boolean).length / verdictList.length : 0,
            cost: metrics.costUsd,
            judgeCost,
            inputTokens: metrics.inputTokens,
            outputTokens: metrics.outputTokens,
            cacheReadTokens: metrics.cacheReadTokens,
            cacheCreationTokens: metrics.cacheCreationTokens,
            turns: metrics.turns,
            wallSeconds: Math.round(agent.wallSeconds * 10) / 10,
            cleanHome: cleanHome !== null,
            fiveHour: quota?.utilization ?? null,
            error: agent.error,
            startedAt,
            graders: verdicts,
            ...(Object.keys(notes).length > 0 ? { graderNotes: notes } : {}),
          };
          summary.push(row);
          console.log(JSON.stringify(row));
          writeFileSync(join(outDir, "summary.json"), JSON.stringify(summary, null, 2), "utf8");
          if (quota?.status === "rejected") {
            console.error(`5-hour window exhausted; resets ${new Date(quota.resetsAt * 1000).toISOString()}. Stopping.`);
            stopped = true;
            break outer;
          }
        }
      }
    }
  } finally {
    cleanHome?.close();
  }
  for (const name of cases) {
    for (const arm of arms) {
      const all = summary.filter((row) => row.case === name && row.arm === arm);
      const rows = all.filter((row) => row.error === null);
      if (all.length > rows.length) console.log(`${name.padEnd(32)} ${arm.padEnd(8)} ${all.length - rows.length} run(s) excluded for errors`);
      if (rows.length === 0) continue;
      const mean = rows.reduce((sum, row) => sum + row.score, 0) / rows.length;
      const cost = rows.reduce((sum, row) => sum + (row.cost ?? 0) + row.judgeCost, 0);
      const seconds = rows.reduce((sum, row) => sum + row.wallSeconds, 0) / rows.length;
      console.log(`${name.padEnd(32)} ${arm.padEnd(8)} ${mean.toFixed(2)} (n=${rows.length}) $${cost.toFixed(2)} ${Math.round(seconds)}s/run`);
    }
  }
  return stopped ? 3 : 0;
}

if (import.meta.main) process.exitCode = main(process.argv.slice(2));
