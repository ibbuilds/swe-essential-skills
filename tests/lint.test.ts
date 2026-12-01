import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { afterEach, beforeEach, describe, test } from "node:test";
import { lintRepo } from "../scripts/lint.ts";

const GOOD_DESCRIPTION = 'Bug diagnosis. Use when the user says "debug this" or "why is this failing", even when the fix looks obvious.';
const USER_INVOKED = "description: x\ndisable-model-invocation: true";

function quote(text: string): string {
  return `'${text.replaceAll("'", "''")}'`;
}

let root: string;

beforeEach(() => {
  root = mkdtempSync(join(tmpdir(), "lint-test-"));
  mkdirSync(join(root, "skills"));
  mkdirSync(join(root, "evals"));
});

afterEach(() => {
  rmSync(root, { recursive: true, force: true });
});

function write(relative: string, text: string): string {
  const path = join(root, relative);
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, text, "utf8");
  return path;
}

function skill(name: string, frontmatter: string, body = "Reproduce the failure before changing code.\n"): string {
  return write(`skills/${name}/SKILL.md`, `---\n${frontmatter}\n---\n\n${body}`);
}

function evalCase(name: string, grader: string | null = "---\ntype: llm\n---\n\nPASS if it reproduces the failure first.\n"): void {
  write(`evals/${name}/prompt.md`, "---\nmax_turns: 4\n---\n\nDebug this failing test.\n");
  if (grader !== null) write(`evals/${name}/graders/criteria.md`, grader);
}

function problems(): string[] {
  return lintRepo(root)[0];
}

function assertOneProblem(fragment: string): void {
  const found = problems();
  assert.equal(found.length, 1, found.join("\n"));
  assert.ok(found[0]!.includes(fragment), `${found[0]} should include ${fragment}`);
}

describe("skills", () => {
  test("valid model-invoked skill with trigger case passes", () => {
    skill("debug", `name: debug\ndescription: ${quote(GOOD_DESCRIPTION)}`);
    evalCase("debug-trigger-direct-1");
    assert.deepEqual(problems(), []);
  });

  test("empty repository passes", () => {
    assert.deepEqual(lintRepo(root), [[], 0, 0]);
  });

  test("model-invoked description needs Use when", () => {
    skill("debug", "description: Diagnoses bugs.");
    evalCase("debug-trigger-direct-1");
    assertOneProblem("'Use when'");
  });

  test("user-invoked skill needs no trigger phrase or case", () => {
    skill("ship", "description: Prepare the current branch for a pull request.\ndisable-model-invocation: true");
    assert.deepEqual(problems(), []);
  });

  test("model-invoked skill needs a trigger case", () => {
    skill("debug", `description: ${quote(GOOD_DESCRIPTION)}`);
    assertOneProblem("debug-trigger-");
  });

  test("long description is rejected", () => {
    skill("debug", `description: 'Use when ${"x".repeat(500)}'`);
    evalCase("debug-trigger-direct-1");
    assertOneProblem("characters");
  });

  test("multi-line description is rejected", () => {
    skill("debug", "description: Use when the user says debug this,\n  even when the fix looks obvious.");
    evalCase("debug-trigger-direct-1");
    assertOneProblem("single line");
  });

  test("block scalar description is rejected", () => {
    skill("debug", "description: >\n  Use when the user says debug this.");
    evalCase("debug-trigger-direct-1");
    assertOneProblem("single line");
  });

  test("unquoted colon reports a YAML error", () => {
    skill("debug", "description: Use when: the user says debug this");
    assertOneProblem("not valid YAML");
  });

  test("missing frontmatter is reported", () => {
    write("skills/debug/SKILL.md", "# Debug\n");
    assertOneProblem("missing YAML frontmatter");
  });

  test("name must match folder", () => {
    skill("debug", `name: debugging\ndescription: ${quote(GOOD_DESCRIPTION)}`);
    evalCase("debug-trigger-direct-1");
    assertOneProblem("must match the folder name");
  });

  test("plugin name prefix is rejected", () => {
    write(".claude-plugin/plugin.json", '{"name": "demo-pack"}');
    skill("demo-pack-debug", USER_INVOKED);
    assertOneProblem("repeat the plugin name");
  });

  test("prefix check needs a plugin manifest", () => {
    skill("demo-pack-debug", USER_INVOKED);
    assert.deepEqual(problems(), []);
  });

  test("names longer than three words are rejected", () => {
    skill("one-two-three-four", USER_INVOKED);
    assertOneProblem("at most three words");
  });

  test("word budget depends on type", () => {
    const body = "word ".repeat(600);
    skill("tdd", USER_INVOKED, body);
    assertOneProblem("budget");
    skill("tdd", `${USER_INVOKED}\nmetadata:\n  type: discipline`, body);
    assert.deepEqual(problems(), []);
  });

  test("unknown type is rejected", () => {
    skill("debug", `${USER_INVOKED}\nmetadata:\n  type: workflow`);
    assertOneProblem("metadata.type");
  });

  test("byte cap", () => {
    skill("debug", `${USER_INVOKED}\nmetadata:\n  type: discipline`, "a".repeat(21_000));
    assertOneProblem("hard cap");
  });

  test("at-link is rejected but scoped packages are not", () => {
    skill("debug", USER_INVOKED, "Read @REFERENCE.md first. Install @types/node.\n");
    assertOneProblem("force-loads");
  });

  test("links must exist and stay inside the skill", () => {
    skill("debug", USER_INVOKED, "See [format](FORMAT.md) and [web](https://example.com).\n");
    assertOneProblem("missing file");
    write("skills/debug/FORMAT.md", "Format\n");
    assert.deepEqual(problems(), []);
    write("skills/other/SKILL.md", "---\ndescription: x\ndisable-model-invocation: true\n---\n");
    skill("debug", USER_INVOKED, "See [other](../other/SKILL.md).\n");
    assertOneProblem("leaves the skill folder");
  });

  test("reference files stay one level deep", () => {
    skill("debug", USER_INVOKED);
    write("skills/debug/assets/TEMPLATE.md", "ok\n");
    assert.deepEqual(problems(), []);
    write("skills/debug/references/DEEP.md", "nested\n");
    assertOneProblem("nested");
  });

  test("CRLF files are accepted", () => {
    const path = skill("debug", USER_INVOKED);
    writeFileSync(path, readFileSync(path, "utf8").replaceAll("\n", "\r\n"));
    assert.deepEqual(problems(), []);
  });
});

describe("eval cases", () => {
  test("case needs a grader", () => {
    evalCase("debug-trigger-direct-1", null);
    assertOneProblem("at least one grader");
  });

  test("grader type must be known", () => {
    evalCase("debug-trigger-direct-1", "---\ntype: judge\n---\n");
    assertOneProblem("type must be one of");
  });

  test("command grader only in shell cases", () => {
    const grader = "---\ntype: command\nrun: bash check.sh\n---\n";
    evalCase("debug-trigger-direct-1", grader);
    assertOneProblem("type must be one of");
    write("evals-shell/debug-behavior-1/prompt.md", "---\nmax_turns: 4\n---\n\nDebug this.\n");
    write("evals-shell/debug-behavior-1/graders/check.md", grader);
    assert.equal(problems().length, 1);
  });

  test("README documents every skill", () => {
    skill("debug", `name: debug\ndescription: ${quote(GOOD_DESCRIPTION)}`);
    evalCase("debug-trigger-direct-1");
    write("README.md", "# Pack\n\n**`tdd`** builds code.\n");
    assertOneProblem("not documented");
    write("README.md", "# Pack\n\n**`debug`** finds causes.\n\nRESULTS_PLACEHOLDER\n");
    assertOneProblem("PLACEHOLDER");
  });

  test("case needs a prompt", () => {
    write("evals/empty-case/graders/criteria.md", "---\ntype: llm\n---\nPASS\n");
    assertOneProblem("prompt.md or case.yaml");
  });

  test("skill grader must be namespaced", () => {
    write(".claude-plugin/plugin.json", '{"name": "demo-pack"}');
    const bare = "---\ntype: tool_used\ntool: Skill\ninput_match: '\"skill\"\\s*:\\s*\"(?:[\\w-]+:)?debug\"'\n---\n";
    evalCase("debug-trigger-direct-1", bare);
    assertOneProblem("demo-pack:<skill>");
  });

  test("namespaced skill grader passes", () => {
    write(".claude-plugin/plugin.json", '{"name": "demo-pack"}');
    const named = "---\ntype: tool_used\ntool: Skill\ninput_match: '\"skill\"\\s*:\\s*\"demo-pack:debug\"'\n---\n";
    evalCase("debug-trigger-direct-1", named);
    assert.deepEqual(problems(), []);
  });

  test("results folder is ignored", () => {
    write("evals/results/2026/report.html", "<html></html>");
    assert.deepEqual(problems(), []);
  });
});
