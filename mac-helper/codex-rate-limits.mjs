#!/usr/bin/env node
import { spawn } from "node:child_process";
import readline from "node:readline";

const CODEX_BIN = process.env.CODEX_BIN || "/Applications/Codex.app/Contents/Resources/codex";
const TIMEOUT_MS = Number(process.env.CODEX_WATCH_TIMEOUT_MS || 15000);

function rpcMessage(method, id, params = {}) {
  return { method, id, params };
}

function percentRemaining(usedPercent) {
  if (typeof usedPercent !== "number") return null;
  return Math.max(0, Math.min(100, 100 - usedPercent));
}

function normalizeWindow(window) {
  if (!window) return null;
  return {
    usedPercent: window.usedPercent ?? null,
    remainingPercent: percentRemaining(window.usedPercent),
    windowDurationMins: window.windowDurationMins ?? null,
    resetsAt: window.resetsAt ?? null,
  };
}

function normalize(accountResult, limitsResult) {
  const rateLimits = limitsResult?.rateLimits ?? {};
  const account = accountResult?.account ?? {};
  return {
    capturedAt: new Date().toISOString(),
    source: "codex-app-server",
    account: {
      type: account.type ?? null,
      planType: account.planType ?? null,
      emailPresent: Boolean(account.email),
    },
    codex: {
      limitId: rateLimits.limitId ?? "codex",
      limitName: rateLimits.limitName ?? null,
      planType: rateLimits.planType ?? null,
      primary: normalizeWindow(rateLimits.primary),
      secondary: normalizeWindow(rateLimits.secondary),
      credits: rateLimits.credits ?? null,
      individualLimit: rateLimits.individualLimit ?? null,
      rateLimitReachedType: rateLimits.rateLimitReachedType ?? null,
    },
    byLimitId: Object.fromEntries(
      Object.entries(limitsResult?.rateLimitsByLimitId ?? {}).map(([key, value]) => [
        key,
        {
          limitId: value.limitId ?? key,
          limitName: value.limitName ?? null,
          planType: value.planType ?? null,
          primary: normalizeWindow(value.primary),
          secondary: normalizeWindow(value.secondary),
          rateLimitReachedType: value.rateLimitReachedType ?? null,
        },
      ]),
    ),
  };
}

async function main() {
  const proc = spawn(CODEX_BIN, ["app-server"], { stdio: ["pipe", "pipe", "pipe"] });
  const rl = readline.createInterface({ input: proc.stdout });
  const responses = new Map();
  let stderr = "";

  proc.stderr.on("data", (chunk) => {
    stderr += chunk.toString();
  });

  const send = (message) => {
    proc.stdin.write(`${JSON.stringify(message)}\n`);
  };

  const waitFor = (id) =>
    new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error(`Timed out waiting for response ${id}`)), TIMEOUT_MS);
      responses.set(id, (message) => {
        clearTimeout(timer);
        if (message.error) reject(new Error(message.error.message || JSON.stringify(message.error)));
        else resolve(message.result);
      });
    });

  rl.on("line", (line) => {
    let message;
    try {
      message = JSON.parse(line);
    } catch {
      return;
    }
    if (message.id != null && responses.has(message.id)) {
      const resolve = responses.get(message.id);
      responses.delete(message.id);
      resolve(message);
    }
  });

  try {
    send(
      rpcMessage("initialize", 1, {
        clientInfo: {
          name: "codex_watch_ultra",
          title: "Codex Watch Ultra",
          version: "0.1.0",
        },
        capabilities: { experimentalApi: true },
      }),
    );
    await waitFor(1);
    send(rpcMessage("initialized", undefined, {}));

    send(rpcMessage("account/read", 2, { refresh: true }));
    const account = await waitFor(2);

    send(rpcMessage("account/rateLimits/read", 3, {}));
    const rateLimits = await waitFor(3);

    console.log(JSON.stringify(normalize(account, rateLimits), null, 2));
  } catch (error) {
    console.error(
      JSON.stringify(
        {
          ok: false,
          error: error.message,
          stderr: stderr.slice(-2000),
        },
        null,
        2,
      ),
    );
    process.exitCode = 1;
  } finally {
    proc.kill();
  }
}

main();

