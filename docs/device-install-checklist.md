# Device Install Checklist

Target: install `CodexUsageiOS` on an iPhone and the standalone `CodexUsageWatch` app on an Apple Watch.

## Before You Start

- Full Xcode is installed.
- Xcode command-line tools point to full Xcode, not only Command Line Tools.
- XcodeGen is installed.
- Node.js 20 or newer is installed.
- iPhone and Apple Watch are connected, unlocked, trusted, and visible to Xcode.
- Developer Mode is enabled for local development builds.
- The Mac and iPhone/Watch are on the same local network.
- `Codex Usage` has Local Network permission enabled after first launch.

## Private Configuration

Copy the example environment file:

```sh
cp .env.example .env.local
```

Fill in:

```text
IPHONE_DEVICE_ID=
WATCH_DEVICE_ID=
IOS_SIGN_IDENTITY=
WATCH_SIGN_IDENTITY=
IOS_PROFILE=
WATCH_PROFILE=
CODEX_WATCH_RELAY_URL=
```

Do not commit `.env.local`, provisioning profiles, certificates, or build logs.

## Relay Check

Start the relay:

```sh
node mac-helper/codex-watch-relay.mjs
```

Verify:

```sh
curl http://127.0.0.1:8765/health
curl http://127.0.0.1:8765/snapshot | jq .
```

## Build And Install

Generate the Xcode project:

```sh
xcodegen generate
```

For normal local development, prefer Xcode automatic signing.

For manual signing with cached profiles:

```sh
./scripts/install-signed-apps.sh
```

If iPhone shows `Unable to Verify App`, `Unverified`, or opens to a black screen, rebuild with fresh Xcode automatic signing. Development provisioning profiles expire and can stop launching after device reboot or OS updates.
