# Privacy And Brand Notes

## Privacy

Codex Watch Ultra is designed as a local companion:

- The Mac relay runs on your local network.
- Usage snapshots are read from the local Codex app server.
- Completion events are stored locally in `~/Library/Application Support/CodexWatchUltra/`.
- iPhone notifications are local notifications.

The project should not collect analytics or upload user data without an explicit product decision and updated privacy policy.

## Public Distribution

Before TestFlight or App Store:

- Add a plain-language privacy policy URL.
- Explain why Local Network permission is needed.
- Explain why notification permission is needed.
- Add error states for relay unreachable, permission denied, and expired development builds.

## Brand

This is an unofficial companion app. Do not imply endorsement by OpenAI or Apple.

Avoid:

- OpenAI or Apple logos in the app icon.
- Naming that looks like an official OpenAI product.
- App Store copy that suggests official integration.

Use:

```text
Unofficial companion app for monitoring Codex usage from your own Mac.
```

Suggested App Store-safe names to evaluate later:

- Agent Watch
- Dev Usage Watch
- AI Work Monitor
- Quota Watch
