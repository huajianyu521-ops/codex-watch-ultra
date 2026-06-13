#!/usr/bin/env node
import { spawnSync } from "node:child_process";
import path from "node:path";
import { fileURLToPath } from "node:url";

const existingNotifier = process.env.CODEX_WATCH_EXISTING_NOTIFIER || "";

const helperDir = path.dirname(fileURLToPath(import.meta.url));
const stopEventHelper = path.join(helperDir, "codex-stop-event.mjs");
const args = process.argv.slice(2);

function run(command, commandArgs) {
  const result = spawnSync(command, commandArgs, { stdio: "inherit" });
  if (result.error) {
    console.error(result.error.message);
  }
}

if (existingNotifier) {
  run(existingNotifier, args);
}

if (args.includes("turn-ended")) {
  run(stopEventHelper, []);
}
