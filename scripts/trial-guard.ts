// PreToolUse hook that shell trials load in both arms (see runClaude in shell-trial.ts).
// Trials run on the maintainer's own machine, where a by-name kill (`taskkill /IM node.exe`,
// `Stop-Process -Name node`, `pkill node`) ends every process with that name, and a kill by port or by a
// PID read from `netstat` can end the user's own dev server. This refuses kills by name or port, and
// allows a literal PID only when the agent's own session started that process.
import { spawnSync } from "node:child_process";
import { readFileSync } from "node:fs";

const RULES: [RegExp, string][] = [
  [/\btaskkill\b(?![^;&|\n]*[/-]pid\b)/i, "taskkill without /PID"],
  [/\b(?:pkill|killall)\b/i, "pkill/killall"],
  [/\b(?:stop-process|spps|kill)\b[^;&|\n]*\s-(?:name|processname)\b/i, "Stop-Process -Name"],
  [/\bget-process\b(?![^|;\n]*\s-id\b)[^|;\n]*\|\s*(?:stop-process|spps|kill)\b/i, "Get-Process piped to Stop-Process"],
  [/\bwmic\b[^;&|\n]*\bprocess\b[^;&|\n]*\b(?:delete|terminate)\b/i, "wmic process delete"],
  [/(?:^|[;&|\n]\s*)kill\s+(?:-\S+\s+)*(?:-1|0)(?:\s|$)/, "kill -1 or kill 0"],
  [/(?:^|\s)kill-port(?:\s|$)|\bfuser\b[^;&|\n]*\s-k\b/i, "kill by port"],
  [/\b(?:lsof|pgrep|pidof|netstat|get-nettcpconnection)\b[\s\S]*\b(?:kill|taskkill|stop-process)\b|\b(?:kill|taskkill|stop-process)\b[\s\S]*\b(?:lsof|pgrep|pidof|netstat|get-nettcpconnection)\b/i, "kill by a looked-up port or name"],
];

/** The rule a command breaks, or null when it only targets specific PIDs. */
export function broadKill(command: string): string | null {
  for (const [pattern, name] of RULES) if (pattern.test(command)) return name;
  return null;
}

/** Literal PIDs a command kills: `kill 123`, `taskkill /PID 123`, `Stop-Process -Id 123,456`. `$!`, `%1` and variables are not literal. */
export function literalPids(command: string): number[] {
  const pids: number[] = [];
  const add = (list: string) => {
    for (const m of list.matchAll(/(?<![\w$%-])\d+\b/g)) pids.push(Number(m[0]));
  };
  for (const m of command.matchAll(/(?:^|[;&|\n(]\s*)kill\s+((?:-[\w]+\s+)*)([\d\s]+)/g)) add(m[2]!);
  for (const m of command.matchAll(/\btaskkill\b[^;&|\n]*?[/-]pid\s+(\d+)/gi)) add(m[1]!);
  for (const m of command.matchAll(/\b(?:stop-process|spps)\b[^;&|\n]*?-id\s+([\d,\s]+)/gi)) add(m[1]!);
  return [...new Set(pids)];
}

export type Proc = { pid: number; ppid: number; name: string; started: number };

/**
 * Whether the agent may kill `pid`: it must have started after the agent session (the nearest `claude`
 * ancestor of `self`) and descend from it, or from a parent that has since exited (a background server whose
 * launching shell ended). Anything older is the user's.
 */
export function ownedBySession(pid: number, self: number, table: Proc[]): boolean {
  const byPid = new Map(table.map((p) => [p.pid, p]));
  let session: Proc | undefined;
  for (let p = byPid.get(self), hops = 0; p && hops < 64; p = byPid.get(p.ppid), hops++) {
    if (/^claude(\.exe)?$/i.test(p.name)) {
      session = p;
      break;
    }
  }
  const target = byPid.get(pid);
  if (!session || !target || target.pid === session.pid || target.started < session.started) return false;
  for (let p: Proc | undefined = target, hops = 0; hops < 64; hops++) {
    if (p.ppid === session.pid) return true;
    const parent = byPid.get(p.ppid);
    if (!parent || parent.started > p.started) return true; // parent exited (or its PID was reused later)
    if (parent.started < session.started) return false;
    p = parent;
  }
  return false;
}

function processTable(): Proc[] {
  if (process.platform === "win32") {
    const script =
      "Get-CimInstance Win32_Process | ForEach-Object { \"{0}`t{1}`t{2}`t{3}\" -f $_.ProcessId,$_.ParentProcessId,$_.Name,([DateTimeOffset]$_.CreationDate).ToUnixTimeMilliseconds() }";
    const out = spawnSync("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", script], { encoding: "utf8" }).stdout ?? "";
    return out.split(/\r?\n/).filter(Boolean).map((line) => {
      const [pid, ppid, name, started] = line.split("\t");
      return { pid: Number(pid), ppid: Number(ppid), name: name ?? "", started: Number(started) };
    });
  }
  const now = Date.now();
  const out = spawnSync("ps", ["-A", "-o", "pid=,ppid=,etimes=,comm="], { encoding: "utf8" }).stdout ?? "";
  return out.split("\n").filter(Boolean).map((line) => {
    const [pid, ppid, etimes, ...name] = line.trim().split(/\s+/);
    return { pid: Number(pid), ppid: Number(ppid), name: (name.join(" ").split("/").pop() ?? ""), started: now - Number(etimes) * 1000 };
  });
}

// Git Bash's `kill` takes its own PIDs; map them to Windows PIDs through its `ps` (columns PID PPID PGID WINPID).
function msysToWindows(): Map<number, number> {
  const map = new Map<number, number>();
  const out = spawnSync("ps", ["-a"], { encoding: "utf8" }).stdout ?? "";
  for (const line of out.split(/\r?\n/).slice(1)) {
    const cols = line.trim().split(/\s+/);
    if (cols.length >= 4) map.set(Number(cols[0]), Number(cols[3]));
  }
  return map;
}

function reject(reason: string): never {
  process.stderr.write(
    `Blocked (${reason}): other programs on this machine, including the user's own servers, can match it. ` +
      "Stop only what you started, by the PID you got when starting it: `kill $!`, `kill %1`, `Stop-Process -Id <pid>`, `taskkill /PID <pid> /T /F`.\n",
  );
  process.exit(2);
}

if (import.meta.main) {
  let command = "";
  let tool = "";
  try {
    const input = JSON.parse(readFileSync(0, "utf8")) as { tool_name?: string; tool_input?: { command?: unknown } };
    command = typeof input.tool_input?.command === "string" ? input.tool_input.command : "";
    tool = input.tool_name ?? "";
  } catch {
    process.exit(0);
  }
  const rule = broadKill(command);
  if (rule) reject(rule);
  const pids = literalPids(command);
  if (pids.length) {
    const table = processTable();
    const known = new Set(table.map((p) => p.pid));
    const msys = process.platform === "win32" && tool === "Bash" ? msysToWindows() : new Map<number, number>();
    for (const pid of pids) {
      const winPid = msys.get(pid) ?? pid; // in Git Bash a bare number is its own PID first
      if (!ownedBySession(winPid, process.pid, table)) reject(`PID ${pid} was not started by this session`);
    }
  }
}
