# Architecture

How SEREVON is built: its modules, the interface each one offers, the threads they run on, and how audio and data move between them. Terms follow [GLOSSARY.md](../GLOSSARY.md). Decisions behind this design are in [docs/adr](adr). Scope and milestones are in [RFC-0001](rfc/0001-serevon-v1.md).

## Principles

- **Deep modules.** Each module hides a lot of behaviour behind a small interface. Callers and tests use the same interface.
- **Seams only where something varies.** A module gets a replaceable implementation only when two real ones exist: shared and exclusive output, or the Apple Music library and a test fixture.
- **The real-time render thread never waits.** Nothing on it allocates, locks, logs or calls the system. Everything else can be slow; the render thread cannot.
- **Files are the listener's.** SEREVON reads music files freely and writes them only when the listener edits tags.

## Modules

```mermaid
flowchart TB
    subgraph App["SEREVON.app (AppKit)"]
        UI[Interface]
    end
    subgraph Kit["SerevonKit (Swift package)"]
        PB[Playback]
        OUT[Output]
        DSP[DSP]
        LIB[Library]
        IMP[Import]
    end
    UI --> PB
    UI --> OUT
    UI --> LIB
    UI --> IMP
    PB --> DSP
    PB --> OUT
    SFB[(SFBAudioEngine)] --- PB
    CA[(Core Audio)] --- OUT
    ITL[(iTunesLibrary)] --- IMP
    GRDB[(GRDB / SQLite)] --- LIB
```

| Module | Owns | Depends on |
|---|---|---|
| **Playback** | The queue, decoding, gapless transitions, CUE regions, the signal path, playback events | DSP, Output, SFBAudioEngine |
| **Output** | Output devices and their settings, shared mode, exclusive mode, rate switching, DoP framing, device events | Core Audio, AVFoundation |
| **DSP** | Equalizer, preamp, ReplayGain gain, volume | Accelerate |
| **Library** | Tracks, albums, playlists, smart playlists, play history, source folders, search, tags, import matching | GRDB. Tags come from Playback, so Library never imports SFBAudioEngine |
| **Import** | Reading the Apple Music library into a snapshot | iTunesLibrary |
| **Interface** | Windows, views, menus, Now Playing, media keys, settings; wires Playback events to the Library | all of the above |

Playback, Library and Import do not know about each other. The Interface connects them: it turns library tracks into a queue, and turns playback events into play history.

Each module in `SerevonKit` is a Swift package target with its own tests. The app target holds only interface code. The code uses Swift 6 with strict concurrency checking.

## Interfaces

The types below are the contract each milestone builds and tests against. A milestone may add to them; changing them needs an update to this file in the same pull request.

### Playback

```swift
@MainActor public final class Player {
    public init(output: Output)
    public func play(_ queue: [QueueEntry], startingAt index: Int)
    public func pause()
    public func resume()
    public func seek(to time: Duration)
    public func skip(by offset: Int)
    public var state: PlaybackState { get }              // observable
    public var signalPath: SignalPath? { get }           // observable; nil when stopped
    public var equalizer: EqualizerSettings { get set }  // applied without a click
    public var events: AsyncStream<PlaybackEvent> { get }
}

public struct QueueEntry: Sendable, Hashable {
    public let id: UUID
    public let file: URL
    public let region: Range<Duration>?   // a CUE region, or nil for the whole file
    public let replayGain: ReplayGainValues?
}

public enum PlaybackState: Sendable { case stopped, playing(QueueEntry.ID, at: Duration), paused(QueueEntry.ID, at: Duration) }

public enum PlaybackEvent: Sendable {
    case started(QueueEntry.ID)
    case finished(QueueEntry.ID, playedFraction: Double)
    case failed(QueueEntry.ID, PlaybackError)
    case underrun(count: Int)
}

public enum PlaybackError: Error, Sendable { case fileMissing, unreadable, unsupportedFormat(String), outputUnavailable(OutputError) }
```

Guarantees:

- Consecutive entries with the same sample rate, sample format and channel count play gaplessly.
- When the next entry needs a different device format, playback drains the buffer, prepares the output again and continues. In exclusive mode this costs a short, deliberate gap, and the signal path says so.
- An entry that fails to open or decode produces `.failed` and playback moves to the next entry.
- `signalPath` changes when the first sample of a new entry is rendered, not when it is decoded.
- If the decoder falls behind, the render thread outputs silence and `.underrun` reports it.

Inside, a decode thread reads about five seconds ahead into a lock-free single-producer, single-consumer ring buffer. Each entry's first frame carries a boundary marker with its format. When the render thread crosses a marker it sets an atomic flag; the main thread reads the flag on a display-link tick and updates `state` and `signalPath`. A format change stops the decoder at the boundary until the output has been prepared for the new format.

SFBAudioEngine supplies the decoders and DSD-to-PCM conversion for DSD64. Only Playback imports it ([ADR-0002](adr/0002-decode-with-sfbaudioengine.md)); the Fixtures test-support target may also import it, to write and check test audio.

### Output

```swift
public final class Output: Sendable {
    public init()
    public var devices: [OutputDevice] { get }                       // observable, hot-plug aware
    public func settings(for device: OutputDevice.ID) -> DeviceSettings
    public func update(_ settings: DeviceSettings, for device: OutputDevice.ID)
    public func open(_ device: OutputDevice.ID, for format: StreamFormat) throws(OutputError) -> OutputSession
    public var events: AsyncStream<OutputEvent> { get }
}

public protocol OutputSession: AnyObject, Sendable {
    var delivered: DeliveredFormat { get }    // what the device actually receives
    func start(_ render: RenderCallback)
    func stop()                               // releases the device and restores its rate
}

public struct DeviceSettings: Codable, Sendable {
    public var mode: OutputMode               // .shared or .exclusive
    public var dop: DoPSupport                // .unknown, .supported, .unsupported
    public var preset: Preset.ID?             // equalizer preset for this device
}

public enum OutputEvent: Sendable { case deviceRemoved(OutputDevice.ID), deviceReturned(OutputDevice.ID), formatChangedExternally(OutputDevice.ID), devicesChanged }
public enum OutputError: Error, Sendable { case deviceGone, deviceBusy, rateRejected(Double), formatUnsupported(StreamFormat) }
```

`Output` is one deep module: it lists devices, stores per-device settings, picks the session type from the device's mode, and reports events. Callers never choose an implementation.

Three implementations of `OutputSession` sit at its internal seam:

| Implementation | Used for | How |
|---|---|---|
| `SharedSession` | Shared mode, AirPlay, Bluetooth | AVAudioEngine output node bound to the device. The device's rate is left alone; the macOS mixer resamples, and the signal path says so. |
| `ExclusiveSession` | Exclusive mode, bit-perfect, DoP | A Core Audio IOProc on the device. It takes hog mode, sets the nominal rate to the track's native rate and picks the stream's physical format. |
| `CaptureSession` | Tests | Records every rendered sample in memory so tests compare output with the file. |

Exclusive mode rules:

- Before taking a device, save its rate to disk. Restore it on stop, quit, sleep, disconnect, and on the next launch after a crash, because the system releases hog mode when a process dies but leaves the rate changed.
- If the device rejects the rate, `open` throws `.rateRejected` and Playback reports `.failed(.outputUnavailable)`. SEREVON never resamples silently in exclusive mode.
- If another process holds the device, `open` throws `.deviceBusy`. A busy device refuses shared clients too, so there is no fallback on the same device; the interface offers another device.
- DoP frames go out only when `dop` is `.supported`, the stream's physical format is 24 bits or more, volume is at unity and no DSP step runs. With `.unknown` or `.unsupported`, DSD64 converts to PCM and the signal path says so; DSD128 and above report `.formatUnsupported`.
- On sleep, sessions stop and release the device; on wake, playback stays paused.
- Device volume uses the device's hardware volume control when it has one. Otherwise the listener sets volume on the DAC, and SEREVON's volume control is disabled in exclusive mode.

Precision: in exclusive mode the IOProc writes 32-bit float samples, which hold 24-bit integer and 32-bit float sources exactly. 32-bit integer sources are bit-perfect only on devices that offer an integer physical format; elsewhere the signal path marks them as reduced to 24 bits.

### DSP

```swift
public final class Equalizer: @unchecked Sendable {
    public init(maxChannels: Int)                                    // preallocates everything
    public func setSettings(_ settings: EqualizerSettings, sampleRate: Double)  // main thread
    public func process(_ buffer: PCMBuffer)                          // render thread; real-time safe
}
```

- Up to 20 filters, designed in 64-bit floating point from the RBJ Audio EQ Cookbook and run through Accelerate.
- Coefficients live in two preallocated banks. `setSettings` fills the inactive bank and publishes it with one atomic index. The render thread ramps from the old coefficients to the new ones over one buffer, so changes never click. Filter state is kept apart from coefficients.
- A sample-rate change recomputes coefficients the same way; nothing is allocated or freed on the render thread.
- The default preamp is minus the peak of the combined response of all filters, plus 0.5 dB of margin. The interface warns when the listener sets a higher preamp.
- Every DSP step is a pure function of its input, its settings and its state. Tests feed buffers and compare against reference values.

### Library

```swift
public final class Library: Sendable {
    public init(databaseURL: URL) throws(LibraryError)
    public func addSourceFolder(_ url: URL) async throws(LibraryError)
    public func trackIDs(matching query: TrackQuery) async throws(LibraryError) -> [Track.ID]
    public func tracks(_ ids: some Collection<Track.ID>) async throws(LibraryError) -> [Track]
    public func observe(_ query: TrackQuery) -> AsyncStream<[Track.ID]>
    public func playlists() async throws(LibraryError) -> [Playlist]
    public func save(_ playlist: Playlist) async throws(LibraryError)
    public func recordPlay(of id: Track.ID, playedFraction: Double, at date: Date) async throws(LibraryError)
    public func editTags(_ edit: TagEdit, of ids: [Track.ID]) async throws(LibraryError) -> TagEditReport
    public func importPlan(from snapshot: MusicLibrarySnapshot) async throws(LibraryError) -> ImportPlan
    public func apply(_ plan: ImportPlan) async throws(LibraryError) -> ImportReport
}
```

- One SQLite database in WAL mode through a GRDB `DatabasePool`: one writer and many readers at the same time, so a scan never blocks browsing.
- Queries return track IDs; the interface fetches rows for the visible part of the table only. This keeps a 100,000-track library within the memory target.
- `TrackQuery` covers browsing, search as you type (SQLite FTS5) and smart playlists. A smart playlist is a stored `TrackQuery`.
- A play counts when at least half the track, or four minutes, has played. A skip counts when the listener moves on before that.
- Source folders are watched with FSEvents; network volumes are polled every 10 minutes because FSEvents misses changes made by other machines. A rescan compares size and modification date before reading tags, and ignores events caused by SEREVON's own tag writes.
- A track whose volume is not mounted is **offline**, not missing; it keeps its place and play history. A track whose file is gone from a mounted volume is **missing**.
- Tracks can live outside source folders, for example after an import or a drag into the window.
- Tag edits write a temporary copy in the same folder, carry over permissions and extended attributes, and replace the original only after the write succeeds.
- Schema changes are numbered migrations. The file is backed up before each migration. A database from a newer app version opens read-only with an explanation.

Core tables: `track`, `album`, `play_history`, `playlist`, `playlist_item`, `source_folder`, and the `track_search` full-text index.

### Import

```swift
public protocol MusicLibrarySource { func read() throws -> MusicLibrarySnapshot }
public struct ITLibrarySource: MusicLibrarySource { public init() }
public struct FixtureSource: MusicLibrarySource { public init(url: URL) }
```

- `ITLibrarySource` reads the Apple Music library through Apple's iTunesLibrary framework. It needs a signed app and the Media & Apple Music permission (`NSAppleMusicUsageDescription`).
- `FixtureSource` reads a checked-in test library, so import is tested without a real Mac library.
- Matching and merging happen in `Library.importPlan(from:)`, because they are database queries. Tracks match by file location first, then by title, artist, album and duration within one second. Ties and non-matches are listed in the plan for the listener to review; nothing is written until `apply`.
- Import is repeatable. Counts take the larger value, dates take the later last played and the earlier date added, and a rating already set in SEREVON is kept.
- Play counts, skip counts, ratings, dates added, last played, playlists and playlist folders carry over. Smart playlists arrive as regular playlists holding their current tracks, because the framework does not expose their rules. Cloud-only and DRM-protected items are listed as not imported.
- File tags win over Apple Music's metadata. Import never writes to music files.

## Threads

```mermaid
flowchart LR
    MAIN[Main thread<br/>Interface, Player commands] --> DEC[Decode thread<br/>reads ~5 s ahead]
    DEC -->|lock-free ring buffer<br/>with boundary markers| RT[Real-time render thread<br/>DSP + output]
    RT -->|atomic flags| MAIN
    MAIN --> DB[(Library database<br/>1 writer, n readers)]
    SCAN[Scan tasks<br/>bounded concurrency] --> DB
```

| Thread | Runs | Rules |
|---|---|---|
| Real-time render | Core Audio IOProc or AVAudioSourceNode render block; DSP | No allocation, locks, Objective-C messaging, Swift reference counting, logging or file access. Buffers are preallocated. Communication is through atomics and the ring buffer. |
| Decode | File reads and decoding into the ring buffer | May block on disk. |
| Main | AppKit, `Player` commands | Never waits on disk or on a database write. |
| Scan tasks and the database writer | Database writes, tag reading | Background priority, bounded concurrency. |

## The signal path

Playback builds a `SignalPath` for each entry from the file's format, every processing step, and the `DeliveredFormat` the output session reports.

```swift
public struct SignalPath: Sendable {
    public let source: StreamFormat
    public let steps: [Step]               // each: name, detail, changesSamples
    public let delivered: DeliveredFormat  // includes .dop when DSD is framed as DoP
    public let mode: OutputMode
    public var isBitPerfect: Bool {
        mode == .exclusive && steps.allSatisfy { !$0.changesSamples } && delivered.carriesUnchanged(source)
    }
}
```

`carriesUnchanged` is true when the device receives the source's samples exactly: the same PCM samples at the same rate, or the same DSD stream framed as DoP. The interface shows the signal path under the transport controls: green and "Bit-perfect" when `isBitPerfect` is true, amber with the first step that changes samples otherwise.

## Errors and recovery

| Event | Behaviour |
|---|---|
| Output device disconnects | Pause and release the device. When it returns within the session, show "Resume on Topping D90" without resuming on its own. |
| Device busy in another app | Report it and offer another device |
| Device rejects the track's rate | Report it; never resample in exclusive mode |
| Decoder falls behind | Output silence, count the underrun, report it |
| App crashed while holding a device | Restore the saved device rate at next launch |
| File missing or unreadable | Skip it, mark the track missing, keep its play history |
| Volume not mounted | Mark its tracks offline; keep them in the library |
| Database migration fails | Restore the pre-migration backup and open read-only |
| Database from a newer version | Open read-only and say which version is needed |
| Tag write fails | Leave the original file untouched and report the error |

## Testing

| Layer | How |
|---|---|
| DSP | Generated reference signals; filter responses compared with Cookbook formulas within 0.1 dB from 20 Hz to 20 kHz at 44.1, 48, 96 and 192 kHz; a coefficient swap produces no step larger than the ramp allows |
| Output | `CaptureSession` proves the rendered samples equal the decoded samples when no step changes them |
| Playback | Gapless joins checked sample by sample across entry boundaries |
| Library | In-memory SQLite; queries, migrations, smart playlist rules, play counting |
| Import | `FixtureSource` with a checked-in library covering playlists, folders, play history and unmatched items |
| Hardware | A manual matrix of DACs and macOS versions for exclusive mode, rate switching and DoP, run before each release |

Test audio is generated by the test suite (tones, sweeps, noise and DSD patterns) and encoded into every v1 format, so no copyrighted recordings enter the repository. A generator also builds a synthetic 100,000-track library for performance tests.

## Repository layout

```text
serevon/
├── Package.swift           root Swift package
├── VERSION                 the app version
├── App/                    Info.plist.in for the app bundle
├── .github/                CI workflow
├── Sources/
│   ├── Playback/           SerevonKit modules
│   ├── Output/
│   ├── DSP/
│   ├── Library/
│   ├── Import/
│   ├── SEREVON/            the app executable: AppKit interface
│   ├── SEREVONCore/        app logic shared by the interface and tests
│   ├── Fixtures/           fixture generators (library, test audio)
│   └── serevon-fixtures/   fixture generator command-line tool
├── Tests/                  <Name>Tests/, one test target per module, plus SEREVONTests and FixturesTests
├── docs/
│   ├── architecture.md     this file
│   ├── rfc/                proposals
│   ├── adr/                decisions
│   └── research/           market and user research
└── scripts/                CI checks, build-app.sh and test-build-app.sh
```
