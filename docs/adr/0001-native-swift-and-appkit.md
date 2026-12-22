# Build the app natively in Swift with AppKit

SEREVON is a Swift app with an AppKit interface, not SwiftUI-first and not cross-platform. Feeling native is a product goal, and AppKit's `NSTableView` is the established way to show 100,000-row tables with live search; SwiftUI lists are not expected to meet the 50 ms search target in [RFC-0001](../rfc/0001-serevon-v1.md), and spike S3 checks AppKit against it. SwiftUI is allowed for self-contained views such as settings and the equalizer editor.

## Considered options

- SwiftUI throughout: less code, but large tables and fine keyboard control are the risk S3 exists to retire.
- Qt, or Tauri with Rust: one codebase for three systems, but it looks and behaves foreign on macOS, and Strawberry already serves that need.
