// Prove each shell case's hidden check discriminates: every `naive*` reference must fail at least one
// command grader and every `sound*` reference must pass all of them. No model calls.
//
// Usage: node scripts/check-references.ts [case-glob]
//
// Reference layout (evals-shell/<case>/reference/): files are grouped into variants by the name before
// the first dot (`sound.Dockerfile` and `sound.dockerignore` are one variant). Within a variant:
// - `<variant>.sh` runs with bash in the scaffolded workdir;
// - `<variant>/` is copied over the workdir;
// - any other file is copied to the path that `reference/DEST` gives it (`sound.yml=.github/workflows/ci.yml`).
import { spawnSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { findBash, fnmatch, frontmatter, runScaffold } from "./shell-trial.ts";

const CASES = resolve(import.meta.dirname, "..", "evals-shell");

export type Variant = { name: string; files: string[] };

/** Group reference entries into variants; names starting with naive or sound only. */
export function variants(entries: string[]): Variant[] {
  const groups = new Map<string, string[]>();
  for (const entry of entries) {
    const name = entry.split(".")[0]!;
    if (!/^(naive|sound)/.test(name)) continue;
    groups.set(name, [...(groups.get(name) ?? []), entry]);
  }
  return [...groups].map(([name, files]) => ({ name, files: files.sort() })).sort((a, b) => a.name.localeCompare(b.name));
}

/** `file=dest/path` lines from reference/DEST. */
export function destinations(text: string): Map<string, string> {
  const map = new Map<string, string>();
  for (const line of text.split(/\r?\n/)) {
    const eq = line.indexOf("=");
    if (eq > 0) map.set(line.slice(0, eq).trim(), line.slice(eq + 1).trim());
  }
  return map;
}

function apply(variant: Variant, refDir: string, dest: Map<string, string>, workdir: string): void {
  for (const file of variant.files) {
    const source = join(refDir, file);
    if (statSync(source).isDirectory()) cpSync(source, workdir, { recursive: true });
    else if (file.endsWith(".sh") && !dest.has(file)) {
      const proc = spawnSync(findBash(), [source], { cwd: workdir, encoding: "utf8", env: { ...process.env, CASE_DIR: dirname(refDir).replace(/\\/g, "/") } });
      if (proc.status !== 0) throw new Error(`${file} failed: ${proc.stderr.trim().slice(0, 300)}`);
    } else {
      const target = dest.get(file);
      if (!target) throw new Error(`${file} has no entry in reference/DEST`);
      mkdirSync(dirname(join(workdir, target)), { recursive: true });
      cpSync(source, join(workdir, target));
    }
  }
}

function commandGraders(caseDir: string): { name: string; run: string }[] {
  const dir = join(caseDir, "graders");
  if (!existsSync(dir)) return [];
  return readdirSync(dir)
    .filter((f) => f.endsWith(".md"))
    .map((f) => ({ name: f.replace(/\.md$/, ""), fields: frontmatter(join(dir, f))[0] }))
    .filter((g) => g.fields["type"] === "command")
    .map((g) => ({ name: g.name, run: String(g.fields["run"]) }));
}

/** Failing grader names for one variant applied to a fresh scaffold. */
function failures(caseDir: string, variant: Variant, graders: { name: string; run: string }[]): string[] {
  const workdir = mkdtempSync(join(tmpdir(), "ref-check-"));
  try {
    runScaffold(caseDir, workdir);
    const refDir = join(caseDir, "reference");
    const destFile = join(refDir, "DEST");
    apply(variant, refDir, destinations(existsSync(destFile) ? readFileSync(destFile, "utf8") : ""), workdir);
    return graders
      .filter((g) => spawnSync(findBash(), ["-c", g.run], { cwd: workdir, encoding: "utf8", timeout: 300_000, env: { ...process.env, CASE_DIR: caseDir.replace(/\\/g, "/") } }).status !== 0)
      .map((g) => g.name);
  } finally {
    rmSync(workdir, { recursive: true, force: true, maxRetries: 3 });
  }
}

function main(argv: string[]): number {
  const pattern = argv[0] ?? "*";
  let problems = 0;
  let checked = 0;
  for (const name of readdirSync(CASES).sort()) {
    const caseDir = join(CASES, name);
    const refDir = join(caseDir, "reference");
    if (!fnmatch(name, pattern) || !existsSync(join(caseDir, "case.yaml")) || !existsSync(refDir)) continue;
    const graders = commandGraders(caseDir);
    const found = variants(readdirSync(refDir));
    if (graders.length === 0 || found.length === 0) continue;
    for (const variant of found) {
      let failed: string[];
      try {
        failed = failures(caseDir, variant, graders);
      } catch (error) {
        console.log(`ERROR ${name} ${variant.name}: ${(error as Error).message}`);
        problems += 1;
        continue;
      }
      const naive = variant.name.startsWith("naive");
      const ok = naive ? failed.length > 0 : failed.length === 0;
      if (!ok) problems += 1;
      console.log(`${ok ? "ok  " : "FAIL"} ${name} ${variant.name}: ${failed.length ? `fails ${failed.join(", ")}` : "passes all"}`);
    }
    checked += 1;
  }
  console.log(`${checked} cases checked, ${problems} problems`);
  return problems === 0 ? 0 : 1;
}

if (import.meta.main) process.exitCode = main(process.argv.slice(2));
