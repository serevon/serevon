# Distribute for free, outside the Mac App Store

SEREVON costs nothing to build and ship. It is distributed through a Homebrew tap that builds the app from source, and as an ad-hoc signed app on GitHub Releases, never through the Mac App Store. The store's terms conflict with GPL-3.0 ([ADR-0006](0006-gpl-3-and-trademark-policy.md)), and the Apple Developer Program fee breaks the zero-cost rule.

## Considered options

- Developer ID signing and notarization: no first-launch warning, but $99 a year.
- Mac App Store: conflicts with GPL-3.0.

## Consequences

Apps built from source by Homebrew carry no quarantine flag, so they open without the Gatekeeper warning. The downloadable app does show it; the release notes explain how to open it. Automatic updates use an in-app check against GitHub Releases instead of Sparkle until the project can sign builds. Spike S2 confirms that the iTunesLibrary framework accepts an ad-hoc signed app.
