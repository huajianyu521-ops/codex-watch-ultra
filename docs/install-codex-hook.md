# Install Codex Completion Notification Hook

Codex Watch Ultra can record a task-completion event whenever a Codex turn stops. The iPhone app can then deliver a local notification that mirrors to Apple Watch.

## Configure Codex Notify

Use an absolute path to this repo on your Mac:

```sh
pwd
```

Add the notify command to `~/.codex/config.toml`:

```toml
notify = ["/absolute/path/to/codex-watch-ultra/mac-helper/codex-notify-wrapper.mjs", "turn-ended"]
```

If you already have an existing Codex notifier, keep it by setting:

```sh
export CODEX_WATCH_EXISTING_NOTIFIER="/absolute/path/to/existing/notifier"
```

## Local Outbox

Events are written to:

```text
~/Library/Application Support/CodexWatchUltra/completion-events.jsonl
```

Each line is one JSON object:

```json
{
  "kind": "codex_turn_completed",
  "status": "completed",
  "taskTitle": "workspace name or configured title",
  "completedAt": "2026-06-12T10:42:32.415Z",
  "deliveredAt": null
}
```

## Safer Test

Run a one-off test without touching the real outbox:

```sh
CODEX_WATCH_EVENT_OUTBOX=/tmp/codex-watch-events.jsonl \
CODEX_WATCH_TASK_TITLE="Apple Watch usage app" \
/absolute/path/to/codex-watch-ultra/mac-helper/codex-stop-event.mjs
```

Then inspect:

```sh
cat /tmp/codex-watch-events.jsonl
```
