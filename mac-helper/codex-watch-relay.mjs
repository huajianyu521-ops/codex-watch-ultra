#!/usr/bin/env node
import { execFile } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);
const port = Number(process.env.CODEX_WATCH_RELAY_PORT || 8765);
const helperPath = path.join(path.dirname(fileURLToPath(import.meta.url)), "codex-rate-limits.mjs");
const outboxPath =
  process.env.CODEX_WATCH_EVENT_OUTBOX ||
  path.join(os.homedir(), "Library", "Application Support", "CodexWatchUltra", "completion-events.jsonl");

let cachedSnapshot = null;

function usageWindow(kind, rawWindow) {
  return {
    id: kind,
    usedPercent: rawWindow.usedPercent,
    remainingPercent: rawWindow.remainingPercent,
    windowDurationMins: rawWindow.windowDurationMins,
    resetsAt: rawWindow.resetsAt ? new Date(rawWindow.resetsAt * 1000).toISOString() : null,
  };
}

function toSnapshot(raw) {
  const codexPlan = raw.codex?.planType?.toLowerCase();
  const planLabel = codexPlan === "pro" ? "Codex Pro" : `Codex ${raw.codex?.planType || raw.account?.planType || "Plan"}`;
  return {
    id: "latest",
    planLabel,
    accountPlanType: raw.account?.planType || null,
    codexPlanType: raw.codex?.planType || null,
    primary: usageWindow("5小时", raw.codex.primary),
    secondary: usageWindow("7天", raw.codex.secondary),
    creditsLabel: `credits ${raw.codex?.credits?.balance || "0"}`,
    rateLimitReachedType: raw.codex?.rateLimitReachedType || null,
    capturedAt: raw.capturedAt,
    sourceHost: os.hostname(),
    latestTaskStatus: latestTaskStatus(),
  };
}

async function readSnapshot() {
  try {
    const { stdout } = await execFileAsync("/usr/bin/env", ["node", helperPath], { timeout: 15_000 });
    cachedSnapshot = toSnapshot(JSON.parse(stdout));
    return cachedSnapshot;
  } catch (error) {
    if (cachedSnapshot) {
      return cachedSnapshot;
    }
    throw error;
  }
}

function readEvents() {
  if (!fs.existsSync(outboxPath)) {
    return [];
  }

  return fs
    .readFileSync(outboxPath, "utf8")
    .split("\n")
    .filter(Boolean)
    .flatMap((line) => {
      try {
        return [JSON.parse(line)];
      } catch {
        return [];
      }
    })
    .map((event) => ({
      id: event.id,
      taskTitle: event.taskTitle || "Codex task",
      status: event.status || "completed",
      completedAt: event.completedAt,
      workspaceName: event.workspaceName || "",
      sourceHost: event.sourceHost || os.hostname(),
      deliveredAt: event.deliveredAt || null,
    }))
    .sort((a, b) => new Date(a.completedAt) - new Date(b.completedAt))
    .slice(-20);
}

function latestTaskStatus() {
  const events = readEvents();
  const latest = events.at(-1);
  if (!latest) {
    return null;
  }
  const formatter = new Intl.DateTimeFormat("zh-CN", {
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  });
  return `最近完成 ${formatter.format(new Date(latest.completedAt))}`;
}

function sendJSON(response, value) {
  response.writeHead(200, {
    "content-type": "application/json; charset=utf-8",
    "cache-control": "no-store",
  });
  response.end(JSON.stringify(value));
}

const server = http.createServer(async (request, response) => {
  try {
    const requestURL = new URL(request.url || "/", `http://${request.headers.host || "localhost"}`);
    if (requestURL.pathname === "/snapshot") {
      sendJSON(response, await readSnapshot());
      return;
    }
    if (requestURL.pathname === "/events") {
      sendJSON(response, readEvents());
      return;
    }
    if (requestURL.pathname === "/health") {
      sendJSON(response, { ok: true, host: os.hostname(), time: new Date().toISOString() });
      return;
    }
    response.writeHead(404);
    response.end("not found");
  } catch (error) {
    response.writeHead(500, { "content-type": "text/plain; charset=utf-8" });
    response.end(error?.stack || String(error));
  }
});

server.listen(port, "0.0.0.0", () => {
  console.log(`Codex Watch relay listening on ${port}`);
});
