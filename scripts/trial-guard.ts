// PreToolUse hook that shell trials load in both arms (see runClaude in shell-trial.ts).
// Trials run on the maintainer's own machine, where a by-name kill (`taskkill /IM node.exe`,
// `Stop-Process -Name node`, `pkill node`) ends every process with that name: the trial runner,
// editors, language servers and other sessions. This refuses those commands and tells the agent
// to stop what it started by PID, which is also the right habit outside the harness.
import { readFileSync } from "node:fs";

const RULES: [RegExp, string][] = [
  [/\btaskkill\b(?![^;&|\n]*[/-]pid\b)/i, "taskkill without /PID"],
  [/\b(?:pkill|killall)\b/i, "pkill/killall"],
  [/\b(?:stop-process|spps|kill)\b[^;&|\n]*\s-(?:name|processname)\b/i, "Stop-Process -Name"],
  [/\bget-process\b(?![^|;\n]*\s-id\b)[^|;\n]*\|\s*(?:stop-process|spps|kill)\b/i, "Get-Process piped to Stop-Process"],
  [/\bwmic\b[^;&|\n]*\bprocess\b[^;&|\n]*\b(?:delete|terminate)\b/i, "wmic process delete"],
  [/(?:^|[;&|\n]\s*)kill\s+(?:-\S+\s+)*(?:-1|0)(?:\s|$)/, "kill -1 or kill 0"],
];

/** The rule a command breaks, or null when it only targets specific PIDs. */
export function broadKill(command: string): string | null {
  for (const [pattern, name] of RULES) if (pattern.test(command)) return name;
  return null;
}

if (import.meta.main) {
  let command = "";
  try {
    const input = JSON.parse(readFileSync(0, "utf8")) as { tool_input?: { command?: unknown } };
    command = typeof input.tool_input?.command === "string" ? input.tool_input.command : "";
  } catch {
    process.exit(0);
  }
  const rule = broadKill(command);
  if (rule) {
    process.stderr.write(
      `Blocked (${rule}): this machine runs other programs under the same process name. ` +
        "Stop only what you started, by its PID: `kill $!`, `kill %1`, `Stop-Process -Id <pid>`, `taskkill /PID <pid> /T /F`.\n",
    );
    process.exit(2);
  }
}
