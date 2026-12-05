// Run `claude plugin eval` against a config folder holding only your credentials, so plugins,
// CLAUDE.md and rules installed in your own config (another skill pack, say) reach no arm.
//
// Usage: node scripts/plugin-eval-clean.ts <claude plugin eval arguments...>
// Example: node scripts/plugin-eval-clean.ts . --case "tickets-trigger-*" --runs 3 --ablation none --trust-plugin --no-publish
import { spawnSync } from "node:child_process";
import { makeCleanHome } from "./shell-trial.ts";

export function evalArgs(argv: string[]): string[] {
  if (argv.length === 0) throw new Error("pass the arguments for `claude plugin eval`, starting with the plugin path");
  return ["plugin", "eval", ...argv];
}

function main(argv: string[]): number {
  let args: string[];
  try {
    args = evalArgs(argv);
  } catch (error) {
    console.error((error as Error).message);
    return 2;
  }
  const home = makeCleanHome();
  const stop = (): void => {
    home.close();
    process.exit(130);
  };
  process.once("SIGINT", stop).once("SIGTERM", stop);
  try {
    const result = spawnSync("claude", args, { stdio: "inherit", env: { ...process.env, ...home.env } });
    if (result.error) console.error(`could not start claude: ${result.error.message}`);
    return result.status ?? 1;
  } finally {
    home.close();
  }
}

if (import.meta.main) process.exitCode = main(process.argv.slice(2));
