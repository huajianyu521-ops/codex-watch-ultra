#!/usr/bin/env node
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const outboxPath =
  process.env.CODEX_WATCH_EVENT_OUTBOX ||
  path.join(os.homedir(), "Library", "Application Support", "CodexWatchUltra", "completion-events.jsonl");

function inferTaskTitle() {
  const cwd = process.env.PWD || process.cwd();
  const workspaceName = path.basename(cwd);
  return process.env.CODEX_WATCH_TASK_TITLE || workspaceName || "Codex task";
}

function main() {
  const now = new Date();
  const cwd = process.env.PWD || process.cwd();
  const event = {
    id: `${now.getTime()}-${Math.random().toString(16).slice(2)}`,
    kind: "codex_turn_completed",
    status: "completed",
    taskTitle: inferTaskTitle(),
    workspaceName: path.basename(cwd),
    cwd,
    completedAt: now.toISOString(),
    sourceHost: os.hostname(),
    deliveredAt: null,
  };

  fs.mkdirSync(path.dirname(outboxPath), { recursive: true });
  fs.appendFileSync(outboxPath, `${JSON.stringify(event)}\n`, "utf8");
  console.log(`Codex Watch event recorded: ${event.taskTitle}`);
}

main();

