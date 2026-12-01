import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, test } from "node:test";

type Entry = { matcher?: string; hooks: { command: string }[] };

const HOOKS = join(import.meta.dirname, "..", "hooks", "hooks.json");
const entries = (JSON.parse(readFileSync(HOOKS, "utf8")) as { hooks: { SessionStart: Entry[] } }).hooks.SessionStart;

function matches(source: string): Entry[] {
  return entries.filter((entry) => new RegExp(`^(?:${entry.matcher ?? ".*"})$`).test(source));
}

describe("SessionStart hook", () => {
  test("reminder runs when context is fresh", () => {
    for (const source of ["startup", "clear", "compact"]) assert.equal(matches(source).length, 1, source);
  });

  test("reminder skips resume where the transcript has it", () => {
    assert.deepEqual(matches("resume"), []);
  });

  test("reminder uses namespaced skill names", () => {
    const command = entries[0]!.hooks[0]!.command;
    for (const skill of ["frontend", "testing", "diagnose", "deps", "done"]) assert.ok(command.includes(`swe-essential-skills:${skill}`), skill);
  });

  test("reminder names every area skill that exists", () => {
    const command = entries[0]!.hooks[0]!.command;
    for (const skill of ["backend", "database", "security", "performance", "llm-feature", "ship", "operations"]) {
      assert.ok(command.includes(skill), skill);
      assert.ok(existsSync(join(import.meta.dirname, "..", "skills", skill, "SKILL.md")), skill);
    }
  });
});
