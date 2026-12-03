import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { collect, markdown, pluginRows, shellRows } from "../scripts/eval-summary.ts";

const run = (passed: boolean, error: string | null = null) => ({ passed, score: passed ? 1 : 0.5, costUsd: 0.1, judgeCostUsd: 0.05, durationSeconds: 20, error });

test("pass rates, mean score, delta and cost per case and arm", () => {
  const rows = pluginRows({
    startedAt: "2026-12-01T00:00:00Z",
    suite: { modelOverride: "claude-opus-5-5", ablation: "with-without" },
    cases: [{ name: "verify-behavior-1", arms: { with: [run(true), run(true), run(false)], without: [run(false), run(false), run(true)] } }],
  });
  const [withArm, withoutArm] = rows;
  assert.equal(withArm?.passes, 2);
  assert.equal(withoutArm?.passes, 1);
  assert.ok(Math.abs((withArm?.meanScore ?? 0) - (1 + 1 + 0.5) / 3) < 1e-9);
  assert.ok(Math.abs((withArm?.costUsd ?? 0) - 0.45) < 1e-9);
  const text = markdown(rows);
  assert.match(text, /\| verify-behavior-1 \| plugin eval \| claude-opus-5-5 \| with \| 2\/3 \| 0\.83 \| \+33 pp \| \$0\.45 \| 20 s \|/);
  assert.match(text, /\| verify-behavior-1 \| plugin eval \| claude-opus-5-5 \| without \| 1\/3 \| 0\.67 \| – \| \$0\.45 \| 20 s \|/);
  assert.match(text, /Total cost: \$0\.90\./);
});

test("a run that errored never counts as a pass, and a missing arm has no delta", () => {
  const rows = pluginRows({
    startedAt: "2026-12-01T00:00:00Z",
    suite: { ablation: "none" },
    cases: [{ name: "x", arms: { with: [run(true, "timeout")] } }],
  });
  assert.equal(rows.length, 1);
  assert.equal(rows[0]?.passes, 0);
  assert.equal(rows[0]?.meanScore, 0);
  assert.equal(rows[0]?.model, "default");
  assert.match(markdown(rows), /\| x \| plugin eval \| default \| with \| 0\/1 \| 0\.00 \| – \|/);
});

test("plugin-eval runs that errored at no cost or on a usage limit are left out", () => {
  const limited = { passed: false, costUsd: 0, durationSeconds: 1, error: "exit 1: You've hit your 5-hour limit" };
  const rows = pluginRows({
    startedAt: "2026-12-01T00:00:00Z",
    suite: { ablation: "none" },
    cases: [{ name: "x", arms: { with: [run(true), limited, { ...limited, error: "exit 1: plugin directory too large" }] } }, { name: "y", arms: { with: [limited] } }],
  });
  assert.deepEqual(rows.map((r) => [r.case, r.runs, r.passes]), [["x", 1, 1]]);
});

test("shell trials group by case and arm; a run passes only when every grader passes", () => {
  const trial = (arm: string, runNo: number, score: number, extra = {}) => ({ case: "tdd-behavior-1", arm, run: runNo, model: "opus", score, cost: 0.2, judgeCost: 0.01, wallSeconds: 60, ...extra });
  const rows = shellRows([trial("with", 1, 1), trial("with", 2, 0.5), trial("without", 1, 0), trial("without", 2, 1, { error: "timeout" })]);
  assert.equal(rows.length, 2);
  const withArm = rows.find((r) => r.arm === "with");
  assert.equal(withArm?.source, "shell trial");
  assert.equal(withArm?.passes, 1);
  assert.equal(withArm?.meanScore, 0.75);
  assert.equal(rows.find((r) => r.arm === "without")?.passes, 0);
  assert.match(markdown(rows), /\| tdd-behavior-1 \| shell trial \| opus \| with \| 1\/2 \| 0\.75 \| \+50 pp \| \$0\.42 \| 60 s \|/);
});

test("harness failures are left out instead of scored zero", () => {
  const base = { case: "x-behavior-1", arm: "with", model: "opus", score: 0 };
  const rows = shellRows([
    { ...base, run: 1, score: 1, cost: 0.4, wallSeconds: 90 },
    { ...base, run: 2, cost: 0, wallSeconds: 2, error: "rate limited: 5-hour window" },
    { ...base, run: 3, cost: 0, wallSeconds: 2 },
    { ...base, run: 4, cost: 0.3, wallSeconds: 80, error: "permission denied: Write" },
  ]);
  assert.equal(rows[0]?.passes, 1);
  assert.equal(rows[0]?.meanScore, 1);
  assert.match(markdown(rows), /\| 1\/1 \|/);
});

test("old shell results without timings show a dash", () => {
  const rows = shellRows([{ case: "done-behavior-1", arm: "with", run: 1, score: 1, cost: 0.23 }]);
  assert.equal(rows[0]?.model, "unknown");
  assert.match(markdown(rows), /\| \$0\.23 \| – \|/);
});

test("collect reads both result kinds, keeps the latest run per case and skips removed cases", () => {
  const root = mkdtempSync(join(tmpdir(), "eval-summary-test-"));
  try {
    for (const dir of ["evals/a-behavior-1", "evals-shell/b-behavior-1", "results/2026-12-01T00-00-00Z", "results/2026-12-02T00-00-00Z", "shell/20261201T000000", "shell/20261202T000000"]) {
      mkdirSync(join(root, dir), { recursive: true });
    }
    const aggregate = (startedAt: string, name: string, passed: boolean) => JSON.stringify({ startedAt, suite: { ablation: "none" }, cases: [{ name, arms: { with: [run(passed)] } }] });
    writeFileSync(join(root, "results/2026-12-01T00-00-00Z/aggregate-result.json"), aggregate("2026-12-01T00:00:00Z", "a-behavior-1", false));
    writeFileSync(join(root, "results/2026-12-02T00-00-00Z/aggregate-result.json"), aggregate("2026-12-02T00:00:00Z", "a-behavior-1", true));
    writeFileSync(join(root, "results/2026-12-02T00-00-00Z/aggregate-result.json.bak"), "not read");
    const trial = (caseName: string, score: number) => ({ case: caseName, arm: "with", run: 1, model: "opus", score, cost: 0.1 });
    writeFileSync(join(root, "shell/20261201T000000/summary.json"), JSON.stringify([trial("b-behavior-1", 0), trial("removed-case", 1)]));
    writeFileSync(join(root, "shell/20261202T000000/summary.json"), JSON.stringify([trial("b-behavior-1", 1)]));
    const rows = collect([join(root, "results"), join(root, "shell")], root);
    assert.deepEqual(rows.map((r) => [r.case, r.source, r.passes]).sort(), [["a-behavior-1", "plugin eval", 1], ["b-behavior-1", "shell trial", 1]]);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("collect keeps the latest run per arm, so a re-run of one arm keeps the other arm's baseline", () => {
  const root = mkdtempSync(join(tmpdir(), "eval-summary-test-"));
  try {
    for (const dir of ["evals-shell/c-behavior-1", "shell/20261201T000000", "shell/20261202T000000", "shell/20261203T000000"]) mkdirSync(join(root, dir), { recursive: true });
    const trial = (arm: string, score: number, startedAt: string) => ({ case: "c-behavior-1", arm, run: 1, model: "opus", score, cost: 0.1, startedAt });
    writeFileSync(join(root, "shell/20261201T000000/summary.json"), JSON.stringify([trial("with", 0, "2026-12-01T00:00:00Z"), trial("without", 0, "2026-12-01T00:01:00Z")]));
    writeFileSync(join(root, "shell/20261202T000000/summary.json"), JSON.stringify([trial("without", 1, "2026-12-02T00:00:00Z")]));
    writeFileSync(join(root, "shell/20261203T000000/summary.json"), JSON.stringify([trial("with", 1, "2026-12-03T00:00:00Z")]));
    const rows = collect([join(root, "shell")], root);
    assert.deepEqual(rows.map((r) => [r.arm, r.passes]).sort(), [["with", 1], ["without", 1]]);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("collect drops a run whose trace shows the 5-hour window rejected, even without a recorded error", () => {
  const root = mkdtempSync(join(tmpdir(), "eval-summary-test-"));
  try {
    for (const dir of ["evals-shell/d-behavior-1", "shell/20261201T000000"]) mkdirSync(join(root, dir), { recursive: true });
    const trial = (runNo: number, score: number) => ({ case: "d-behavior-1", arm: "with", run: runNo, model: "opus", score, cost: 0.1, wallSeconds: 20 });
    writeFileSync(join(root, "shell/20261201T000000/summary.json"), JSON.stringify([trial(1, 1), trial(2, 0.5)]));
    writeFileSync(
      join(root, "shell/20261201T000000/d-behavior-1-with-2.jsonl"),
      JSON.stringify({ type: "rate_limit_event", rate_limit_info: { unifiedWindows: { five_hour: { utilization: 1, status: "rejected" } } } }) + "\n",
    );
    const rows = collect([join(root, "shell")], root);
    assert.deepEqual(rows.map((r) => [r.runs, r.passes]), [[1, 1]]);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test("a run on the default model and one naming that model share a label", () => {
  const base = { startedAt: "2026-12-01T00:00:00Z", cases: [{ name: "x", arms: { with: [run(true, null)] } }] };
  const implicit = pluginRows({ ...base, suite: { ablation: "none" } }, "claude-opus-5-5");
  const explicit = pluginRows({ ...base, suite: { ablation: "none", modelOverride: "claude-opus-5-5" } }, "claude-opus-5-5");
  assert.equal(implicit[0]?.model, explicit[0]?.model);
});
