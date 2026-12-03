// Summarize eval runs into a Markdown table: `claude plugin eval` results (aggregate-result.json)
// and shell-trial results (summary.json from scripts/shell-trial.ts).
// Usage: node scripts/eval-summary.ts <dir-or-result.json>... [--out evals/RESULTS.md] [--default-model <id>]
// --default-model names the model plugin evals ran without --model, so a later run that named it replaces them.
import { existsSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";

type PluginRun = { score?: number; passed: boolean; costUsd: number; judgeCostUsd?: number; durationSeconds: number; error: string | null };
type PluginCase = { name: string; arms: Record<string, PluginRun[] | undefined> };
export type Aggregate = { startedAt: string; suite: { modelOverride?: string; ablation: string }; cases: PluginCase[] };
export type ShellRun = {
  case: string;
  arm: string;
  run: number;
  model?: string;
  score: number;
  cost?: number | null;
  judgeCost?: number;
  wallSeconds?: number;
  error?: string | null;
  startedAt?: string;
};

type Source = "plugin eval" | "shell trial";
type Run = { passed: boolean; score: number; costUsd: number; seconds: number | null };

export type Row = {
  case: string;
  source: Source;
  model: string;
  arm: string;
  runs: number;
  passes: number;
  meanScore: number;
  costUsd: number;
  secondsPerRun: number | null;
};

function armRow(base: Pick<Row, "case" | "source" | "model">, arm: string, runs: Run[]): Row {
  const timed = runs.filter((r) => r.seconds !== null);
  return {
    ...base,
    arm,
    runs: runs.length,
    passes: runs.filter((r) => r.passed).length,
    meanScore: runs.reduce((sum, r) => sum + r.score, 0) / runs.length,
    costUsd: runs.reduce((sum, r) => sum + r.costUsd, 0),
    secondsPerRun: timed.length ? timed.reduce((sum, r) => sum + (r.seconds ?? 0), 0) / timed.length : null,
  };
}

/** A plugin-eval run that errored before the model did any work (usage limit, oversized plugin folder): it says nothing about the skill. */
export function pluginHarnessFailure(r: PluginRun): boolean {
  return Boolean(r.error) && (r.costUsd === 0 || /hit your .*limit|rate limit/i.test(String(r.error)));
}

/**
 * One row per case and arm from a `claude plugin eval` aggregate, without harness failures. A run that errored never passes.
 * A run without `--model` is labelled `defaultModel`, so naming that model explicitly in another run counts as the same model.
 */
export function pluginRows(aggregate: Aggregate, defaultModel = "default"): Row[] {
  const model = aggregate.suite.modelOverride ?? defaultModel;
  return aggregate.cases.flatMap((c) =>
    Object.entries(c.arms).flatMap(([arm, runs]) => {
      const valid = (runs ?? []).filter((r) => !pluginHarnessFailure(r));
      if (valid.length === 0) return [];
      const mapped = valid.map((r): Run => {
        const passed = r.passed && !r.error;
        return { passed, score: r.error ? 0 : (r.score ?? (passed ? 1 : 0)), costUsd: r.costUsd + (r.judgeCostUsd ?? 0), seconds: r.durationSeconds };
      });
      return [armRow({ case: c.name, source: "plugin eval", model }, arm, mapped)];
    }),
  );
}

/** A run the harness decided (rate limit, refused tool, no model call): it says nothing about the skill. */
export function harnessFailure(r: ShellRun): boolean {
  if (r.error && /^(rate limited|permission denied|no result event)/.test(r.error)) return true;
  return r.cost === 0 && (r.wallSeconds ?? 0) < 10;
}

/** One row per case and arm from a shell-trial summary, without harness failures. A run passes when every grader passes and nothing errored. */
export function shellRows(runs: ShellRun[]): Row[] {
  const groups = new Map<string, ShellRun[]>();
  for (const r of runs.filter((run) => !harnessFailure(run))) {
    const key = `${r.case}\u0000${r.model ?? "unknown"}\u0000${r.arm}`;
    groups.set(key, [...(groups.get(key) ?? []), r]);
  }
  return [...groups.values()].map((group) => {
    const first = group[0]!;
    const mapped = group.map((r): Run => ({
      passed: r.score === 1 && !r.error,
      score: r.error ? 0 : r.score,
      costUsd: (r.cost ?? 0) + (r.judgeCost ?? 0),
      seconds: r.wallSeconds ?? null,
    }));
    return armRow({ case: first.case, source: "shell trial", model: first.model ?? "unknown" }, first.arm, mapped);
  });
}

function deltas(rows: Row[]): Map<Row, number> {
  const out = new Map<Row, number>();
  for (const row of rows) {
    if (row.arm !== "with") continue;
    const without = rows.find((r) => r.case === row.case && r.source === row.source && r.model === row.model && r.arm === "without");
    if (without) out.set(row, row.passes / row.runs - without.passes / without.runs);
  }
  return out;
}

const ARM_ORDER = ["with", "without"];

export function markdown(all: Row[]): string {
  const armRank = (arm: string): number => {
    const index = ARM_ORDER.indexOf(arm);
    return index === -1 ? ARM_ORDER.length : index;
  };
  const sorted = [...all].sort(
    (a, b) => a.case.localeCompare(b.case) || a.source.localeCompare(b.source) || a.model.localeCompare(b.model) || armRank(a.arm) - armRank(b.arm),
  );
  const delta = deltas(sorted);
  const lines = [
    "# Eval results",
    "",
    "Generated by `npm run eval:summary` from `claude plugin eval` runs and shell trials (`npm run trial`). A run passes only when every grader passes; mean score is the average share of graders passed, and an errored run scores 0. Behavior cases compare the plugin (`with`) with a no-plugin baseline (`without`); trigger cases run with the plugin only, and a near-miss passes when the skill stays silent. Cost includes judge calls.",
    "",
    "| Case | Source | Model | Arm | Pass rate | Mean score | Delta | Cost | Time per run |",
    "| --- | --- | --- | --- | --- | --- | --- | --- | --- |",
    ...sorted.map((r) => {
      const d = delta.get(r);
      const deltaText = d === undefined ? "–" : `${d > 0 ? "+" : ""}${Math.round(d * 100)} pp`;
      const time = r.secondsPerRun === null ? "–" : `${Math.round(r.secondsPerRun)} s`;
      return `| ${r.case} | ${r.source} | ${r.model} | ${r.arm} | ${r.passes}/${r.runs} | ${r.meanScore.toFixed(2)} | ${deltaText} | $${r.costUsd.toFixed(2)} | ${time} |`;
    }),
  ];
  const total = all.reduce((sum, r) => sum + r.costUsd, 0);
  lines.push("", `Total cost: $${total.toFixed(2)}.`);
  return lines.join("\n") + "\n";
}

/** Older trials recorded a run cut off by the 5-hour limit as a normal run; its trace still shows the rejection. */
export function rateLimitedTrace(file: string): boolean {
  if (!existsSync(file)) return false;
  return /"five_hour":\{[^}]*"status":"rejected"/.test(readFileSync(file, "utf8"));
}

type Found = { file: string; kind: "aggregate" | "summary" };

function findResults(path: string): Found[] {
  if (!existsSync(path)) return [];
  if (statSync(path).isFile()) {
    const name = basename(path);
    return name === "aggregate-result.json" ? [{ file: path, kind: "aggregate" }] : name === "summary.json" ? [{ file: path, kind: "summary" }] : [];
  }
  return readdirSync(path).flatMap((entry) => findResults(join(path, entry)));
}

// `20261118T211607` (the shell-trial folder name) to an ISO-like string that sorts with `startedAt`.
function folderTime(file: string): string {
  const match = /^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})$/.exec(basename(dirname(file)));
  return match ? `${match[1]}-${match[2]}-${match[3]}T${match[4]}:${match[5]}:${match[6]}` : "";
}

/**
 * Latest result per source, case, model and arm wins, so a re-run replaces an older one, and re-running one arm
 * keeps the other arm's latest result. Cases that no longer exist are skipped.
 */
export function collect(inputs: string[], root = ".", defaultModel = "default"): Row[] {
  const latest = new Map<string, { at: string; row: Row }>();
  const keep = (source: Source, model: string, caseName: string, at: string, rows: Row[]): void => {
    for (const row of rows) {
      const key = `${source}\u0000${caseName}\u0000${model}\u0000${row.arm}`;
      const seen = latest.get(key);
      if (!seen || seen.at < at) latest.set(key, { at, row });
    }
  };
  for (const { file, kind } of inputs.flatMap(findResults)) {
    const data: unknown = JSON.parse(readFileSync(file, "utf8"));
    if (kind === "aggregate") {
      const aggregate = data as Aggregate;
      const byCase = new Map<string, Row[]>();
      for (const row of pluginRows(aggregate, defaultModel)) byCase.set(row.case, [...(byCase.get(row.case) ?? []), row]);
      for (const group of byCase.values()) {
        const first = group[0]!;
        if (!existsSync(join(root, "evals", first.case))) continue;
        keep("plugin eval", first.model, first.case, aggregate.startedAt, group);
      }
    } else if (Array.isArray(data)) {
      const runs = (data as ShellRun[])
        .filter((r) => r && typeof r.case === "string" && typeof r.arm === "string")
        .map((r) => (!r.error && rateLimitedTrace(join(dirname(file), `${r.case}-${r.arm}-${r.run}.jsonl`)) ? { ...r, error: "rate limited: 5-hour window (from trace)" } : r));
      const byArm = new Map<string, ShellRun[]>();
      for (const r of runs) {
        const key = `${r.case}\u0000${r.model ?? "unknown"}\u0000${r.arm}`;
        byArm.set(key, [...(byArm.get(key) ?? []), r]);
      }
      for (const group of byArm.values()) {
        const first = group[0]!;
        if (!existsSync(join(root, "evals-shell", first.case))) continue;
        const at = group.map((r) => r.startedAt ?? "").sort().pop() || folderTime(file);
        keep("shell trial", first.model ?? "unknown", first.case, at, shellRows(group));
      }
    }
  }
  return [...latest.values()].map((v) => v.row);
}

if (import.meta.main) {
  const args = process.argv.slice(2);
  const option = (name: string): string | undefined => {
    const i = args.indexOf(name);
    if (i < 0) return undefined;
    const value = args[i + 1];
    args.splice(i, 2);
    return value;
  };
  const out = option("--out");
  const defaultModel = option("--default-model") ?? "default";
  const text = markdown(collect(args, ".", defaultModel));
  if (out) writeFileSync(out, text, "utf8");
  else process.stdout.write(text);
}
