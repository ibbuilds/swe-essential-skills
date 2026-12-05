import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { test } from "node:test";
import { mkdirSync, mkdtempSync, existsSync, rmSync, utimesSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { sweepStaleConfigs, condensed, dumps, fnmatch, lastMessage, metricsOf, toolCalls, trialBase, deniedTools, fiveHour, spreadUntil, pluginDirFor, noModelCall, failureDetail, type Event } from "../scripts/shell-trial.ts";

const events: Event[] = [
  { type: "assistant", message: { content: [{ type: "text", text: "Looking." }, { type: "tool_use", name: "Skill", input: { skill: "swe-essential-skills:done", note: "é" } }] } },
  { type: "user", message: { content: [{ type: "tool_result", content: [{ type: "text", text: "one\ntwo" }] }] } },
  {
    type: "result",
    result: "All done.",
    total_cost_usd: 0.25,
    num_turns: 4,
    usage: { input_tokens: 10, output_tokens: 200, cache_read_input_tokens: 3000, cache_creation_input_tokens: 400 },
  },
];

test("case globs match like fnmatch", () => {
  assert.ok(fnmatch("tdd-behavior-1", "*-behavior-?"));
  assert.ok(fnmatch("tdd-behavior-1", "tdd-*"));
  assert.ok(fnmatch("tdd-behavior-1", "[st]dd-behavior-1"));
  assert.ok(!fnmatch("tdd-behavior-1", "done-*"));
  assert.ok(!fnmatch("tdd-behavior-10", "tdd-behavior-1"));
});

test("dumps matches Python's json.dumps spacing and ASCII escaping", () => {
  assert.equal(dumps({ a: [1, "é"], b: null }), '{"a": [1, "é"], "b": null}');
  assert.equal(dumps({ a: [1, "é"] }, { compact: true, ascii: true }), '{"a":[1,"\\u00e9"]}');
});

test("tool calls, final message and condensed transcript come from stream events", () => {
  assert.deepEqual(toolCalls(events).map((call) => call.name), ["Skill"]);
  assert.equal(lastMessage(events), "All done.");
  assert.equal(condensed(events), 'SAYS: Looking.\nCALL Skill: {"skill": "swe-essential-skills:done", "note": "é"}\nRESULT: one\n  two');
});

test("cost, tokens and turns are read from the result event", () => {
  assert.deepEqual(metricsOf(events), { costUsd: 0.25, inputTokens: 10, outputTokens: 200, cacheReadTokens: 3000, cacheCreationTokens: 400, turns: 4 });
  assert.deepEqual(metricsOf([]), { costUsd: null, inputTokens: null, outputTokens: null, cacheReadTokens: null, cacheCreationTokens: null, turns: null });
});

test("--help prints usage without running anything", () => {
  const result = spawnSync(process.execPath, ["scripts/shell-trial.ts", "--help"], { cwd: new URL("..", import.meta.url), encoding: "utf8" });
  assert.equal(result.status, 0);
  assert.match(result.stdout, /--clean-home/);
});

test("trial folders stay outside the plugin root", () => {
  const root = process.platform === "win32" ? "E:/repo" : "/repo";
  const outside = process.platform === "win32" ? "C:/Temp" : "/var/tmp";
  assert.equal(trialBase(outside, root), outside);
  const inside = trialBase(process.platform === "win32" ? "E:/repo/tmp" : "/repo/tmp", root);
  assert.ok(!inside.startsWith(root), inside);
});

test("a run with refused tools is flagged as an error", () => {
  assert.equal(deniedTools([{ type: "result", permission_denials: [{ tool_name: "Write" }, { tool_name: "Write" }] } as Event]), "permission denied: Write");
  assert.equal(deniedTools([{ type: "result" } as Event]), null);
});

test("the 5-hour window comes from the last rate limit event", () => {
  const ev = (status: string, utilization: number): Event => ({ type: "rate_limit_event", rate_limit_info: { status, unifiedWindows: { five_hour: { utilization, resetsAt: 100, status } } } }) as Event;
  assert.deepEqual(fiveHour([ev("allowed", 0.4), ev("allowed_warning", 0.9)]), { utilization: 0.9, resetsAt: 100, status: "allowed_warning" });
  assert.equal(fiveHour([{ type: "result" } as Event]), null);
});

test("usage is spread across the 5-hour window", () => {
  const reset = 18_000; // window started at 0
  const q = (utilization: number) => ({ utilization, resetsAt: reset, status: "allowed" });
  assert.equal(spreadUntil(q(0.05), 0.85, 60), null, "under the 10% floor");
  assert.equal(spreadUntil(q(0.5), 0.85, 9_000), null, "on pace at half time");
  assert.equal(spreadUntil(q(0.5), 0.85, 3_600), Math.ceil(18_000 - 18_000 * (1 - 0.4 / 0.85)), "ahead of pace waits");
  assert.equal(spreadUntil(q(0.5), 0.85, 3_600, false), null, "burst does not wait");
  assert.equal(spreadUntil(q(0.9), 0.85, 3_600, false), reset + 60, "past pauseAt waits for the reset");
  assert.equal(spreadUntil(q(0.9), 0.85, 20_000), null, "a stale reading is ignored");
});

test("sweepStaleConfigs removes only old trial config copies", () => {
  const base = mkdtempSync(join(tmpdir(), "sweep-"));
  try {
    for (const name of ["shell-trial-config-old", "shell-trial-config-new", "other-old"]) mkdirSync(join(base, name));
    const old = new Date(Date.now() - 13 * 60 * 60 * 1000);
    utimesSync(join(base, "shell-trial-config-old"), old, old);
    utimesSync(join(base, "other-old"), old, old);
    assert.deepEqual(sweepStaleConfigs(base), ["shell-trial-config-old"]);
    assert.equal(existsSync(join(base, "shell-trial-config-new")), true);
    assert.equal(existsSync(join(base, "other-old")), true);
  } finally {
    rmSync(base, { recursive: true, force: true });
  }
});

test("each arm loads its own plugin folder", () => {
  assert.equal(pluginDirFor("with", undefined, "/repo"), "/repo");
  assert.equal(pluginDirFor("without"), null);
  assert.equal(pluginDirFor("current", "."), process.cwd());
  assert.throws(() => pluginDirFor("current"), /needs --current/);
  assert.throws(() => pluginDirFor("candidate"), /unknown arm/);
});

test("an unknown arm or a current arm without its folder is refused before any run", () => {
  for (const args of [["x", "--arms", "current"], ["x", "--arms", "bogus"]]) {
    const result = spawnSync(process.execPath, ["scripts/shell-trial.ts", ...args], { cwd: new URL("..", import.meta.url), encoding: "utf8" });
    assert.equal(result.status, 2);
  }
});

test("trial folders also stay outside the current arm's plugin", () => {
  const [a, b] = process.platform === "win32" ? ["E:/candidate", "E:/release"] : ["/candidate", "/release"];
  const tmp = process.platform === "win32" ? "E:/release/tmp" : "/release/tmp";
  assert.equal(trialBase(tmp, a), tmp);
  assert.notEqual(trialBase(tmp, [a, b]), tmp);
});

test("the clean plugin-eval wrapper refuses to run without arguments", () => {
  const result = spawnSync(process.execPath, ["scripts/plugin-eval-clean.ts"], { cwd: new URL("..", import.meta.url), encoding: "utf8" });
  assert.equal(result.status, 2);
  assert.match(result.stderr, /plugin path/);
});

test("a run that never reached the model is flagged, a real one is not", () => {
  const result = (cost: number, output: number): Event[] => [{ type: "result", total_cost_usd: cost, usage: { output_tokens: output } }];
  assert.equal(noModelCall(result(0, 0)), "no model call");
  assert.equal(noModelCall(result(0.25, 3000)), null);
});

test("a failing grader keeps the tail of its output", () => {
  assert.equal(failureDetail("FAIL: no README.md\n"), "FAIL: no README.md");
  assert.equal(failureDetail("", "spawn bash ENOENT"), "spawn bash ENOENT");
  const long = failureDetail(`${"x".repeat(1000)}FAIL: last`);
  assert.ok(long.endsWith("FAIL: last") && long.length === 401);
});
