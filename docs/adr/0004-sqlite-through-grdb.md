# Store the library in SQLite through GRDB

The library is one SQLite database in WAL mode, accessed through [GRDB](https://github.com/groue/GRDB.swift) (MIT), with FTS5 for filter-as-you-type. WAL gives one writer and many readers, so a scan never blocks browsing, and smart playlists become plain SQL queries.

## Considered options

- Core Data or SwiftData: Apple-native, but opaque query plans and no full-text search make the 100k-track filter target hard to meet and harder to debug.
- A custom file format: no query engine, and every feature would rebuild one.
