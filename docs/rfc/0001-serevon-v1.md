# RFC-0001: SEREVON v1

| Field | Value |
|---|---|
| Status | accepted (owner Mushfikur Rahman, 2026-12-22; decisions: macOS 14+, universal binary, GitHub-hosted CI, zero-cost distribution per ADR-0005, SwiftPM build per ADR-0007) |
| Date | 2026-12-22 |
| Author | Mushfikur Rahman (@Mushfikur007) |
| Owner | Mushfikur Rahman (@Mushfikur007) |
| Area | Playback, Output, DSP, Library, Import, Interface |
| Sources | [docs/research/2026-12-22-mac-player-gaps.md](../research/2026-12-22-mac-player-gaps.md): market and user research. [docs/architecture.md](../architecture.md): modules, interfaces and failure handling. [GLOSSARY.md](../../GLOSSARY.md): terms. |

## Problem

A Mac listener who owns their music and cares how it sounds has no single app to play it. Today they combine three:

- **An audiophile player** (Colibri, Fidelia, Audirvana) for exclusive mode, rate switching, bit-perfect output and DSD. These manage a library poorly, and Audirvana costs $80 a year.
- **A library player** (Swinsian, foobar2000 for Mac, Apple Music) for browsing, smart playlists and tags. These have weak audio output. Apple Music has no DSD and no rate switching, and users report it locking up the Mac.
- **A system equalizer** (eqMac, SoundSource). These process audio outside the player, so they cannot follow its exclusive mode; eqMac routes everything through a virtual device fixed at one rate, which defeats rate switching.

MusicBee, the player Mac users most often wish for in the research threads, has no Mac version. No alternative imports an Apple Music library with its play history, so leaving Apple Music means losing years of play counts, ratings and dates added. Listeners stay where they are.

## Goals

1. **Bit-perfect in exclusive mode.** With no processing, the output device receives exactly the samples in the file at the track's native rate: every PCM format up to 24-bit integer and 32-bit float, and DSD through DoP. 32-bit integer is bit-perfect where the device offers an integer format.
2. **One library for 100,000+ tracks** that stays fast: browse, search as you type, smart playlists, tag editing.
3. **An equalizer that respects the signal path.** Parametric filters and headphone profiles inside the player, at the track's native rate, in shared and exclusive mode alike.
4. **Leave Apple Music in one step.** Import tracks, playlists, playlist folders and play history. Smart playlists arrive as their current tracks.
5. **Honest about the sound.** The signal path shows, at every moment, what happens to the samples and whether playback is bit-perfect.
6. **The fastest player on the Mac.** Native controls, keyboard-first, accessible, and within the quality bars below, which CI measures on every release candidate.

## Constraints

- **Zero cost.** Building, testing and shipping SEREVON costs nothing: free tools, GitHub-hosted runners on a public repository, no paid accounts or services.
- **Command Line Tools are enough** to build and test ([ADR-0007](../adr/0007-build-with-swift-package-manager.md)). Xcode, also free, is needed only for profiling.

## Non-goals

- Streaming services in v1. Apple Music and Spotify do not allow third-party playback; TIDAL and Qobuz need a partner agreement. Qobuz may follow in a later RFC.
- Playing DRM-protected files, including tracks downloaded from an Apple Music subscription.
- MQA. The format is closed and needs a licence.
- Windows, Linux, iPhone or Android in v1. Android is planned as a separate later effort.
- The Mac App Store. Its terms conflict with GPL-3.0 (see [ADR-0005](../adr/0005-distribute-outside-the-mac-app-store.md)).
- A system-wide equalizer for other apps. It needs an audio driver and is a separate RFC.

## Anti-goals

The project fails if any of these become true, even when the features work:

- The listener cannot tell whether what they hear is bit-perfect.
- An update, a crash or a scan changes the listener's files or tags without an explicit edit.
- Audio drops out because the interface or a library scan is busy.
- The app uses the network for anything the listener did not turn on: no analytics, no tracking.
- It looks or behaves like a web page in a Mac window.

## Shape

### Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| **A. Swift + AppKit, SFBAudioEngine for decoding, our own exclusive output** | Fastest to a native v1. Output sits behind one interface with shared and exclusive sessions. | **Chosen.** See [ADR-0001](../adr/0001-native-swift-and-appkit.md), [ADR-0002](../adr/0002-decode-with-sfbaudioengine.md), [ADR-0003](../adr/0003-two-output-paths.md). |
| B. Swift interface + our own engine in Zig | The engine could be shared with a later Android app, but rebuilding decoding and DSD costs months before v1. | Rejected for v1. |
| C. Cross-platform (Qt, or Tauri with Rust) | One codebase for three systems; feels foreign on macOS. Strawberry already serves this need. | Rejected. Feeling native is a goal. |

### The product

```text
┌───────────────────────────────────────────────────────────────────────┐
│ ◀◀  ▶  ▶▶   Ballade No. 1 — Krystian Zimerman        ⏵ 2:31 / 9:47  │
│ ● Bit-perfect · FLAC 24/96 → Topping D90 · 24/96 · Exclusive        │
├──────────────┬────────────────────────────────────────────────────────┤
│ Library      │ Genre        │ Album artist     │ Album              │
│  Tracks      │ Classical  ▸ │ Krystian Zimerman│ Chopin: Ballades   │
│  Albums      │ Jazz         │ Martha Argerich  │ Debussy: Préludes  │
│  Artists     ├──────────────┴──────────────────┴────────────────────┤
│ Playlists    │ #  Title            Time   Format     Plays  Added   │
│  Late night  │ 1  Ballade No. 1    9:47   FLAC 24/96   41   2019-03 │
│  ⚙ Unplayed │ 2  Ballade No. 2    7:22   FLAC 24/96   17   2019-03 │
│ Devices      │                                                       │
│  Topping D90 │ 🔍 search as you type                                  │
└──────────────┴────────────────────────────────────────────────────────┘
```

The second line is the signal path. It turns amber with the reason when a step changes the samples, for example "Equalizer on" or "Shared mode: macOS resamples to 48 kHz".

New output devices start in shared mode, because exclusive mode silences other apps on that device. The listener turns exclusive mode on per device, and SEREVON remembers it.

### Architecture

[docs/architecture.md](../architecture.md) holds the interfaces, threads, failure handling and test approach. In short:

```mermaid
flowchart LR
    UI[Interface] --> PB[Playback]
    UI --> OUT[Output]
    UI --> LIB[Library]
    UI --> IMP[Import]
    PB --> DSP[DSP]
    PB --> OUT
```

- **Playback** owns the queue, decoding through SFBAudioEngine, gapless transitions, CUE regions and the signal path, and emits playback events.
- **Output** owns devices, per-device settings, and shared and exclusive sessions with rate switching and DoP.
- **DSP** owns the equalizer, preamp, ReplayGain gain and volume, all safe on the render thread.
- **Library** owns the database, scanning, search, playlists, play history, tag edits and import matching.
- **Import** reads Apple Music through Apple's iTunesLibrary framework into a snapshot.
- **Interface** wires them together; the modules do not depend on each other.

### Quality bars

Measured on a base M1 MacBook Air, macOS 14, with the synthetic 100,000-track library on the internal SSD. CI runs the measurable ones on every release candidate.

| Measure | Target | Method |
|---|---|---|
| Launch to a usable window | under 1 s | Warm launch; from process start until the track table has drawn its first rows (signposts in Instruments) |
| Search as you type | 95th percentile under 50 ms | From keystroke to the table showing results, over 200 recorded queries |
| First scan | at least 500 tracks per second | Cold cache, synthetic library with the v1 format mix |
| CPU while playing | under 2 % of one core | FLAC 24/96, equalizer off, 5 minutes, measured with `powermetrics` |
| Energy | "Low" in Activity Monitor's energy impact | Playing in the background with the window closed |
| Memory | under 300 MB | `phys_footprint` with the full library open and scrolled end to end |
| Dropouts during a rescan | zero | Full rescan while playing; no underrun events and no device overload notifications |
| Gap between gapless tracks | zero samples | `CaptureSession` across every v1 format |
| Accessibility | every control labelled; every action reachable from the keyboard | Accessibility Inspector audit and a keyboard-only walkthrough before each release |

## Contracts

SEREVON v1 has no server and no public API. Its contracts are the interfaces in [docs/architecture.md](../architecture.md), the files it reads and writes, and its stored data.

| Contract | Rule |
|---|---|
| Bundle identifier | `io.github.serevon.SEREVON`, fixed before M0 because settings and stored data depend on it |
| Audio files | Read-only, except when the listener edits tags. Tag writes go to a temporary copy in the same folder that replaces the file only after the write succeeds. |
| Library database | One SQLite file in `~/Library/Application Support/SEREVON/`. Numbered migrations; backup before each; a newer database opens read-only. |
| Apple Music | Read-only through the iTunesLibrary framework. |
| Presets | JSON files, one per preset. Headphone profiles import from AutoEq's `ParametricEQ.txt` format. |
| Settings | `UserDefaults` under the bundle identifier. |
| Output device | Exclusive mode restores the device's previous rate on stop, quit, sleep, disconnect, and at the next launch after a crash. |
| Network | Update checks against GitHub Releases and headphone-profile downloads, both over HTTPS. Both can be turned off. |

## Scope

### In v1

- **Formats:** FLAC, ALAC, WAV, AIFF, APE, WavPack, MP3, AAC, Opus, Ogg Vorbis; PCM up to 32-bit and 768 kHz where the device supports it; DSF and DFF.
- **Output:** shared and exclusive mode per device, rate switching, DoP to DACs marked as supporting it, DSD64 to PCM otherwise, signal path, hot-plug.
- **Playback:** queue, gapless, ReplayGain (track and album), CUE regions, Now Playing and media keys, mini player.
- **Equalizer:** up to 20 parametric filters, automatic preamp, presets, headphone profiles from AutoEq, a preset per output device.
- **Library:** source folders on internal, external and network volumes; tracks outside source folders; column browser; search as you type; smart playlists with nested rules; batch tag editing; album art.
- **Import:** repeatable import of tracks, playlists, playlist folders and play history from Apple Music.
- **Distribution:** a Homebrew tap that builds from source, an ad-hoc signed app on GitHub Releases, and an in-app update check ([ADR-0005](../adr/0005-distribute-outside-the-mac-app-store.md)).

### Out of v1

| Item | Where it goes |
|---|---|
| Customizable panels and layouts | v2 RFC |
| Remote control from a phone browser, served by a Ziex web server | v2 RFC |
| Library server speaking the Subsonic protocol, built on Ziex | v2 RFC |
| Format conversion | v2 RFC |
| Audio Unit plug-ins, visualizer | later |
| DSD128 and above converted to PCM | later; v1 sends them as DoP or reports them unsupported |
| Importing an iTunes `Library.xml` file | later |
| System-wide equalizer | separate RFC |
| Android app | separate project |

## Build order

Spikes are throwaway code that answer the questions that could change the design. Each runs before the milestone it de-risks.

```mermaid
flowchart TD
    M0[M0 foundation] --> S1[S1 exclusive output and DoP]
    M0 --> S2[S2 Apple Music read]
    M0 --> S3[S3 100k-row table]
    S1 --> M1[M1 playback core]
    S3 --> M2[M2 library]
    M1 --> M2
    M1 --> M3[M3 exclusive output]
    M3 --> M4[M4 equalizer]
    S2 --> M5[M5 import and tags]
    M2 --> M5
    M4 --> M6[M6 v1.0 release]
    M5 --> M6
```

| Step | Delivers | Done when |
|---|---|---|
| M0 Foundation | Repository, docs, CI, Swift package and app skeleton, app bundling, test-audio and library generators | CI builds and tests on every pull request and produces an ad-hoc signed `SEREVON.app` on every main commit |
| S1 | IOProc with hog mode, rate switching and DoP on real DACs | A DoP DAC reports DSD lock; a digital loopback recording matches the file sample for sample at 44.1, 96 and 192 kHz; the `OutputSession` interface in the architecture holds or is revised |
| S2 | Read the Apple Music library with iTunesLibrary | From an ad-hoc signed app: play counts, skip counts, ratings, dates, playlist folders and smart playlists read from a real library; the fields the framework lacks are listed |
| S3 | AppKit table over the synthetic 100k library | Search as you type meets 50 ms at the 95th percentile |
| M1 Playback core | Decoding, shared sessions, queue, gapless, ReplayGain, CUE regions, Now Playing, media keys | Every v1 format in the generated corpus plays gaplessly through `CaptureSession`; ReplayGain matches reference gains within 0.01 dB; CUE regions start and end on the right sample |
| M2 Library | Database, source folders, scanning, browser, search, smart playlists, play counting | Meets the scan, search and memory bars; offline volumes keep their tracks |
| M3 Exclusive output | Exclusive sessions, rate switching, DoP, the signal path, crash rate restore | The loopback check passes on three DACs from the hardware matrix; the signal path is correct for every case in its test table |
| M4 Equalizer | Filters, automatic preamp, presets, headphone profiles, per-device presets | Responses within 0.1 dB of reference; no clicks on change; AutoEq files import; per-device presets switch with the device |
| M5 Import and tags | Apple Music import, tag editing, album art | The fixture library imports with every play-history field intact and re-imports without duplicates; tag edits survive a reread and never touch the original on failure |
| M6 v1.0 | Release | Every quality bar met, the hardware matrix passed, release notes published |

## Open decisions

Decisions marked **needed** block the step named; the default applies if no answer comes.

| Decision | Options | Default | Status |
|---|---|---|---|
| Minimum macOS | 14 Sonoma; 15 Sequoia | 14 | decided: 14 |
| Intel Macs | Universal binary; Apple silicon only | Universal | decided: universal |
| CI runners | GitHub-hosted, free for public repositories; another provider | GitHub-hosted | decided: GitHub-hosted |
| Signing | Developer ID ($99 a year); ad-hoc | Ad-hoc | decided: ad-hoc, zero cost |
| Test hardware | Which DACs, including at least one with DoP; a digital loopback recorder | — | needed before S1 |
| Team and timeline | Number of builders; target date | One maintainer; no date | needed before S1 |
| Headphone profiles | Bundle AutoEq results; download on demand | Download on demand over HTTPS and cache, with a security review of the parser | open |
| Crash reports | None; opt-in service | None: listeners attach macOS crash reports to issues | open |
| Code of Conduct contact | Maintainer's GitHub profile; project email | GitHub profile until the project has a domain | open |
| Trademark search | Now; before v1.0 | Before the first public release | open |
| Logo and mascot | Brand RFC | Brand RFC after this one is accepted | open |
