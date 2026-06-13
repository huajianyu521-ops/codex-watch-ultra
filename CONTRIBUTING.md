# Contributing

Thanks for taking a look at Codex Watch Ultra.

## Local Setup

1. Install Xcode, XcodeGen, and Node.js.
2. Run `xcodegen generate`.
3. Start the relay with `node mac-helper/codex-watch-relay.mjs`.
4. Run `./scripts/check.sh`.

Device signing is intentionally local. Do not include provisioning profiles, certificates, Apple account details, device ids, or build logs in pull requests.

## Good First Contributions

- Improve setup docs.
- Add clearer relay diagnostics.
- Add a first-run relay URL screen.
- Improve Watch layouts for more sizes.
- Add TestFlight/App Store packaging notes.

## Pull Request Checklist

- No local secrets or signing material.
- `./scripts/check.sh` passes or the failure is documented.
- README/docs updated for user-facing behavior.
- Screenshots updated when UI changes.
