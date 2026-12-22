# Architecture decision records

Write an ADR when a decision is all three of these:

- Hard to reverse.
- Surprising without context.
- The result of a real trade-off.

Name the file `NNNN-short-title.md` with the next free number, and add a row to the table below. CI fails when the table and the files disagree.

## Format

- Title.
- The decision, in 1 to 3 sentences.
- Optional: Status, Considered options, Consequences.

## Recorded

| ADR | Decision | Status |
|---|---|---|
| [0001](0001-native-swift-and-appkit.md) | Build the app natively in Swift with AppKit | accepted |
| [0002](0002-decode-with-sfbaudioengine.md) | Decode with SFBAudioEngine inside Playback | accepted |
| [0003](0003-two-output-paths.md) | Send audio through two output paths: shared and exclusive | accepted |
| [0004](0004-sqlite-through-grdb.md) | Store the library in SQLite through GRDB | accepted |
| [0005](0005-distribute-outside-the-mac-app-store.md) | Distribute for free, outside the Mac App Store | accepted |
| [0006](0006-gpl-3-and-trademark-policy.md) | License the code under GPL-3.0 and protect the name | accepted |
| [0007](0007-build-with-swift-package-manager.md) | Build everything with Swift Package Manager | accepted |
