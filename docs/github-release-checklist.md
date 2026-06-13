# GitHub Release Checklist

Use this before making the repository public.

## Safety

- [ ] `build/` is ignored and not staged.
- [ ] `.env.local` is ignored and not staged.
- [ ] No provisioning profiles, certificates, `.ipa`, or `.xcarchive` files are staged.
- [ ] No Apple account emails are present.
- [ ] No personal Team ID or device IDs are present.
- [ ] No local IP addresses or private hostnames are present.
- [ ] No raw Codex account payloads are present.

Run:

```sh
rg -n "TEAMID|Apple Development|mobileprovision|\\.p12|\\.cer|192\\.168|@|DEVICE_ID|/Users/" .
```

Review every match before publishing.

## Repository Metadata

Recommended repo name:

```text
codex-watch-ultra
```

Recommended one-line description:

```text
Unofficial Apple Watch companion for Codex usage and task-completion alerts.
```

Recommended topics:

```text
apple-watch
watchos
swiftui
codex
developer-tools
productivity
xcodegen
openai
```

## First Release

- [ ] README hero screenshot is visible.
- [ ] Setup guide works from a clean clone.
- [ ] License is present.
- [ ] Contributing and security notes are present.
- [ ] Issue templates are present.
- [ ] Roadmap issues are created.
- [ ] Social preview image is uploaded in GitHub settings.

Suggested tag:

```text
v0.1.0
```

Suggested release title:

```text
Codex Watch Ultra v0.1.0 - Apple Watch usage dashboard and completion alerts
```

## Launch Posts

Use the scripts in `content/social-launch-kit.md` and link to the GitHub repo after the README is polished.
