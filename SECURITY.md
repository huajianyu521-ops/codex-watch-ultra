# Security Policy

## Supported Versions

This project is experimental. Security fixes target the latest `main` branch.

## Reporting a Vulnerability

Please open a private security advisory on GitHub if available, or contact the maintainer through the repository profile.

## Sensitive Local Data

Do not publish:

- Apple certificates or provisioning profiles
- Apple account email addresses
- Team IDs unless intentionally public
- iPhone or Apple Watch device identifiers
- Local network IP addresses or hostnames
- Codex account email or raw account payloads
- Build logs that include local paths or signing output

The app is designed to read local Codex usage and completion events from your own Mac relay. Review the code before running it on a shared network.
