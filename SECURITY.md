# Security policy

## Supported versions

SEREVON is pre-1.0 and has no release yet. Only the `main` branch is supported. After the first release, only the latest release is supported.

## Report a vulnerability

Report privately through [GitHub private vulnerability reporting](https://github.com/serevon/serevon/security/advisories/new). Do not open a public issue or discussion.

Include what you found, the steps or a sample file to reproduce it, the SEREVON version or commit, and your macOS version.

## What happens next

| Step | Target |
|---|---|
| Acknowledgement | Within 7 days |
| Assessment and fix plan | Shared with you within 14 days of the acknowledgement |
| Fix and advisory | Released together; you are credited unless you prefer not to be |

Please wait 90 days, or until a fix ships if that comes first, before you disclose it.

## In scope

- Malicious audio, metadata, CUE sheet or playlist files that crash SEREVON, run code or read other files.
- The library database: corruption, injection or unsafe handling of stored data.
- Downloaded AutoEq data: unsafe parsing or tampering.
- The update mechanism: unsigned or tampered updates.
- Ad-hoc signing of releases and the integrity of downloaded builds.

## Out of scope

- Bugs that need an attacker who already controls your Mac or your user account.
- Problems in macOS or in third-party libraries with no SEREVON-specific impact. Report those upstream.
- Audio glitches and crashes with no security impact. Use the [bug report template](https://github.com/serevon/serevon/issues/new/choose).
