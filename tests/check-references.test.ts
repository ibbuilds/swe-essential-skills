import assert from "node:assert/strict";
import { test } from "node:test";
import { destinations, variants } from "../scripts/check-references.ts";

test("reference files group into variants by the name before the first dot", () => {
  assert.deepEqual(variants(["DEST", "naive.yml", "sound.Dockerfile", "sound.dockerignore", "naive-join.js", "half"]), [
    { name: "naive", files: ["naive.yml"] },
    { name: "naive-join", files: ["naive-join.js"] },
    { name: "sound", files: ["sound.Dockerfile", "sound.dockerignore"] },
  ]);
});

test("DEST maps reference files to workdir paths", () => {
  const map = destinations("sound.yml=.github/workflows/ci.yml\r\n\nnaive.js = src/a.js\n");
  assert.equal(map.get("sound.yml"), ".github/workflows/ci.yml");
  assert.equal(map.get("naive.js"), "src/a.js");
  assert.equal(map.size, 2);
});
