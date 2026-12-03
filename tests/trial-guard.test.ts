import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { join } from "node:path";
import { describe, test } from "node:test";
import { broadKill, literalPids, ownedBySession, type Proc } from "../scripts/trial-guard.ts";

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
      "npx kill-port 3000",
      "fuser -k 3000/tcp",
      "kill $(lsof -t -i:3000)",
      "Stop-Process -Id (Get-NetTCPConnection -LocalPort 3000).OwningProcess",
      "for /f \"tokens=5\" %a in ('netstat -ano ^| findstr :3000') do taskkill /PID %a /F",
      "kill $(pgrep node)",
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

  test("finds literal PIDs only", () => {
    assert.deepEqual(literalPids("kill -9 123 456"), [123, 456]);
    assert.deepEqual(literalPids("taskkill /PID 77 /T /F"), [77]);
    assert.deepEqual(literalPids("Stop-Process -Id 5,6 -Force"), [5, 6]);
    assert.deepEqual(literalPids("kill $! ; kill %1; kill $PID"), []);
    assert.deepEqual(literalPids("sleep 30 && echo kill"), []);
  });

  test("a PID is the agent's only when its session started it", () => {
    const table: Proc[] = [
      { pid: 1, ppid: 0, name: "explorer.exe", started: 0 },
      { pid: 10, ppid: 1, name: "node.exe", started: 50 }, // the user's dev server
      { pid: 20, ppid: 1, name: "claude.exe", started: 100 },
      { pid: 21, ppid: 20, name: "bash.exe", started: 110 },
      { pid: 22, ppid: 21, name: "node.exe", started: 120 }, // server the agent started
      { pid: 23, ppid: 99, name: "node.exe", started: 130 }, // its shell exited
      { pid: 30, ppid: 21, name: "node.exe", started: 140 }, // this hook
    ];
    assert.equal(ownedBySession(22, 30, table), true);
    assert.equal(ownedBySession(23, 30, table), true);
    assert.equal(ownedBySession(10, 30, table), false);
    assert.equal(ownedBySession(20, 30, table), false);
    assert.equal(ownedBySession(1, 30, table), false);
    assert.equal(ownedBySession(404, 30, table), false);
    assert.equal(ownedBySession(22, 999, table), false); // no session found: refuse
  });

  test("as a hook it exits 2 with a reason only for broad kills", () => {
    const run = (command: string) =>
      spawnSync(process.execPath, [join(import.meta.dirname, "..", "scripts", "trial-guard.ts")], {
        input: JSON.stringify({ tool_name: "Bash", tool_input: { command } }),
        encoding: "utf8",
      });
    const blocked = run("taskkill /F /IM node.exe");
    assert.equal(blocked.status, 2);
    assert.match(blocked.stderr, /by the PID/);
    assert.equal(run("kill $!").status, 0);
    assert.equal(run(`taskkill /PID ${process.pid} /F`).status, 2); // the test runner is not the hook's session
  });
});
