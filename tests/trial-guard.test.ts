import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { join } from "node:path";
import { describe, test } from "node:test";
import { broadKill } from "../scripts/trial-guard.ts";

describe("trial guard", () => {
  test("blocks kills by name or of every process", () => {
    for (const command of [
      "taskkill /F /IM node.exe",
      "pkill -f server.js || taskkill //F //IM node.exe",
      "taskkill /F /FI \"IMAGENAME eq node.exe\"",
      "killall node",
      "Stop-Process -Name node -Force",
      "Get-Process node | Stop-Process -Force",
      "get-process -name node | kill",
      "wmic process where name=\"node.exe\" delete",
      "kill -9 -1",
      "sleep 1; kill 0",
    ]) assert.notEqual(broadKill(command), null, command);
  });

  test("allows stopping specific PIDs", () => {
    for (const command of [
      "kill $!",
      "kill %1",
      "kill -9 12345",
      "taskkill /PID 4242 /T /F",
      "Stop-Process -Id 4242 -Force",
      "Get-Process -Id 4242 | Stop-Process",
      "Get-Process node | Select-Object Id, StartTime",
      "npm run kill-port-docs",
      "node server.js & PID=$!; curl localhost:3000; kill $PID",
    ]) assert.equal(broadKill(command), null, command);
  });

  test("as a hook it exits 2 with a reason only for broad kills", () => {
    const run = (command: string) =>
      spawnSync(process.execPath, [join(import.meta.dirname, "..", "scripts", "trial-guard.ts")], {
        input: JSON.stringify({ tool_name: "Bash", tool_input: { command } }),
        encoding: "utf8",
      });
    const blocked = run("taskkill /F /IM node.exe");
    assert.equal(blocked.status, 2);
    assert.match(blocked.stderr, /by its PID/);
    assert.equal(run("kill $!").status, 0);
  });
});
