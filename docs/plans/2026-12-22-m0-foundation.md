# M0 Foundation implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Swift package that builds and tests with only the Command Line Tools, a script that turns it into an ad-hoc signed universal `SEREVON.app`, generators for test audio and a synthetic 100,000-track library, and CI that runs all of it for free.

**Architecture:** One root `Package.swift` holds the five SerevonKit modules (Playback, Output, DSP, Library, Import), the `SEREVON` app target, a `Fixtures` library for generators and a `serevon-fixtures` command. `scripts/build-app.sh` builds each architecture, joins them with `lipo`, writes `Info.plist`, embeds any dynamic frameworks and signs ad hoc.

**Tech stack:** Swift 6.0 tools, Swift 6 language mode, Swift Testing, AppKit, SFBAudioEngine 0.15.x, GitHub Actions on GitHub-hosted macOS runners.

**Spec:** [docs/rfc/0001-serevon-v1.md](../rfc/0001-serevon-v1.md) (M0 row of the build order) and [docs/architecture.md](../architecture.md). Decisions: [ADR-0005](../adr/0005-distribute-outside-the-mac-app-store.md), [ADR-0007](../adr/0007-build-with-swift-package-manager.md).

## Global constraints

- Zero cost: free tools only; CI on GitHub-hosted standard runners.
- Builds and tests with the Command Line Tools alone; no `.xcodeproj`, no `xcodebuild`.
- `platforms: [.macOS(.v14)]`; Swift 6 language mode with strict concurrency.
- Bundle identifier `io.github.serevon.SEREVON`; `LSMinimumSystemVersion` `14.0`.
- Universal binary: `arm64` and `x86_64`.
- Every commit follows [CONTRIBUTING.md](../../CONTRIBUTING.md): imperative subject without prefix, `Refs #N`, `git commit -s`.
- No copyrighted audio in the repository: every test signal is generated.
- Dependencies must be GPL-3.0 compatible (MIT, BSD-2/3, LGPL).

## Review focus

1. **A machine with only the Command Line Tools.** `swift build`, `swift test` and `scripts/build-app.sh` must work without Xcode. Pinned by Task 3's test running in CI, where no Xcode-only tool is called.
2. **SFBAudioEngine's binary frameworks inside the app.** If any are dynamic, the app crashes at launch unless they are embedded and signed. Pinned by Task 3's launch test after Task 5 adds the dependency.
3. **The same seed must give the same fixtures on every machine.** Swift's default random generator cannot be seeded. Pinned by Task 4 and Task 6 golden-value tests on a SplitMix64 generator.
4. **Hostile metadata in the synthetic library:** empty album artists, 500-character titles, right-to-left text, emoji, combining accents, duplicate album names under different artists. Pinned by Task 6's metadata coverage test.
5. **24-bit WAV packing and odd-sized chunks.** Off-by-one byte packing corrupts every downstream test. Pinned by Task 4's byte-exact header and round-trip tests.

---

### Task 1: Package skeleton

**Files:**
- Create: `Package.swift`
- Create: `Sources/Playback/Playback.swift`, `Sources/Output/Output.swift`, `Sources/DSP/DSP.swift`, `Sources/Library/Library.swift`, `Sources/Import/Import.swift`
- Create: `Tests/PlaybackTests/PlaybackTests.swift` and one test file per module in the same pattern
- Modify: `docs/architecture.md` (Repository layout section)

**Interfaces:**
- Produces: library targets `Playback`, `Output`, `DSP`, `Library`, `Import`; product `SerevonKit` containing all five. Each module file declares `public enum <Module> { public static let name = "<Module>" }`, the namespace later milestones fill.

- [ ] **Step 1: Write one test per module**: `@Test func moduleIsNamed() { #expect(DSP.name == "DSP") }` and the same for the other four.
- [ ] **Step 2: Run `swift test`.** Expected: fails, no `Package.swift`.
- [ ] **Step 3: Write `Package.swift`**: swift-tools-version 6.0, `platforms: [.macOS(.v14)]`, the five targets and their test targets, `swiftLanguageModes: [.v6]`.
- [ ] **Step 4: Write the five module files.**
- [ ] **Step 5: Run `swift build && swift test`.** Expected: 5 tests pass.
- [ ] **Step 6: Update the repository layout in `docs/architecture.md`** to the root-package layout: `Package.swift`, `Sources/<Module>/`, `Sources/SEREVON/`, `Sources/SEREVONCore/`, `Sources/Fixtures/`, `Sources/serevon-fixtures/`, `Tests/<Module>Tests/`.
- [ ] **Step 7: Commit**: `Create the Swift package with the five SerevonKit modules`.

### Task 2: App target

**Files:**
- Create: `Sources/SEREVON/main.swift`; `Sources/SEREVONCore/AppDelegate.swift`, `Sources/SEREVONCore/AppVersion.swift`, `Sources/SEREVONCore/CommandLine.swift`
- Modify: `Package.swift`
- Test: `Tests/SEREVONTests/VersionTests.swift`

**Interfaces:**
- Consumes: the five modules from Task 1.
- Produces: library target `SEREVONCore` (all app logic) and executable product `SEREVON` (`main.swift` only). `SEREVON --version` prints `SEREVON <version>` and exits 0 without opening a window. `AppVersion.current: String` reads `CFBundleShortVersionString` from the bundle, falling back to `"0.0.0-dev"` outside a bundle.

- [ ] **Step 1: Write `@Test func versionFallsBackOutsideABundle() { #expect(AppVersion.current == "0.0.0-dev") }`.** The executable's logic lives in a small `SEREVONCore` library target so it is testable; `main.swift` only calls into it.
- [ ] **Step 2: Run it.** Expected: fails to compile.
- [ ] **Step 3: Implement** `AppVersion`, the `--version` flag, and an `NSApplication` with an `AppDelegate` that opens one window titled "SEREVON" and a standard app menu (About, Hide, Quit with ⌘Q).
- [ ] **Step 4: Run `swift test` and `swift run SEREVON --version`.** Expected: tests pass; prints `SEREVON 0.0.0-dev`.
- [ ] **Step 5: Commit**: `Open a native window from the SEREVON app target`.

### Task 3: Universal app bundle

**Files:**
- Create: `scripts/build-app.sh`, `scripts/test-build-app.sh`, `App/Info.plist.in`, `VERSION`

**Interfaces:**
- Consumes: product `SEREVON` from Task 2.
- Produces: `scripts/build-app.sh [--configuration release|debug]` writes `build/SEREVON.app`. `VERSION` holds `0.1.0-dev`.

- [ ] **Step 1: Write `scripts/test-build-app.sh`**, which runs the build and asserts:
  - `lipo -archs build/SEREVON.app/Contents/MacOS/SEREVON` prints `x86_64 arm64` in either order;
  - `plutil -extract CFBundleIdentifier raw build/SEREVON.app/Contents/Info.plist` prints `io.github.serevon.SEREVON`;
  - `LSMinimumSystemVersion` is `14.0`, `CFBundleShortVersionString` equals `VERSION`, `NSAppleMusicUsageDescription` is present and non-empty;
  - `codesign --verify --deep --strict build/SEREVON.app` exits 0;
  - `build/SEREVON.app/Contents/MacOS/SEREVON --version` prints `SEREVON 0.1.0-dev`.
- [ ] **Step 2: Run it.** Expected: fails, no script.
- [ ] **Step 3: Implement `build-app.sh`**: `swift build -c release --arch arm64` and `--arch x86_64` separately (multi-arch in one call needs Xcode), `lipo -create`, fill `Info.plist.in` with the version, copy any `.framework` from the build products into `Contents/Frameworks` and add `@executable_path/../Frameworks` with `install_name_tool -add_rpath` when present, then `codesign --force --deep --sign - --options runtime`.
- [ ] **Step 4: Run `scripts/test-build-app.sh`.** Expected: every assertion passes.
- [ ] **Step 5: Commit**: `Bundle a universal, ad-hoc signed SEREVON.app`.

### Task 4: Test signals, WAV and DSF writers

**Files:**
- Create: `Sources/Fixtures/SplitMix64.swift`, `Sources/Fixtures/Signal.swift`, `Sources/Fixtures/WAVWriter.swift`, `Sources/Fixtures/DSFWriter.swift`
- Modify: `Package.swift` (library target `Fixtures`, test target `FixturesTests`)
- Test: `Tests/FixturesTests/SignalTests.swift`, `WAVWriterTests.swift`, `DSFWriterTests.swift`

**Interfaces:**
- Produces:
  - `struct SplitMix64: RandomNumberGenerator { init(seed: UInt64) }`
  - `enum Signal { case sine(hz: Double, amplitude: Double), sweep(fromHz: Double, toHz: Double, amplitude: Double), noise(seed: UInt64, amplitude: Double), silence, impulse }`
  - `func render(_ signal: Signal, sampleRate: Int, channels: Int, frames: Int) -> [[Double]]`, one array per channel, values in −1…1.
  - `enum SampleFormat { case int16, int24, int32, float32 }`
  - `func writeWAV(_ channels: [[Double]], sampleRate: Int, format: SampleFormat, to url: URL) throws`
  - `func writeDSF(dsd64Pattern seed: UInt64, channels: Int, seconds: Double, to url: URL) throws`

- [ ] **Step 1: Write tests:**
  - `SplitMix64(seed: 1)` gives `0x910A2DEC89025CC1` first; seed 0 gives `0xE220A8397B1DCDAF`.
  - `render(.sine(hz: 1000, amplitude: 0.5), sampleRate: 48000, channels: 2, frames: 48)` has a peak of 0.5 within 1e-9 and both channels equal.
  - A 24-bit stereo WAV of 3 frames is exactly 44 + 18 bytes, with `fmt ` values: format 1, block align 6, byte rate `rate × 6`.
  - Round trip: write int16, int24, int32 and float32 WAVs and read them back with `AVAudioFile`; samples match the quantized input exactly.
  - Files with more than 2 channels or 24/32-bit use `WAVE_FORMAT_EXTENSIBLE`; `AVAudioFile` opens a 6-channel 24-bit file.
  - The DSF file's header reads back: `DSD ` chunk, format version 1, sample rate 2822400, bits per sample 1, block size per channel 4096.
- [ ] **Step 2: Run `swift test --filter FixturesTests`.** Expected: fails to compile.
- [ ] **Step 3: Implement the four files.** Quantize with round-half-away-from-zero and clamp; little-endian throughout; pad odd-sized chunks with one zero byte.
- [ ] **Step 4: Run the tests.** Expected: all pass.
- [ ] **Step 5: Commit**: `Generate test signals and write them as WAV and DSF`.

### Task 5: Encoded test-audio corpus

**Files:**
- Create: `Sources/Fixtures/Corpus.swift`, `Sources/serevon-fixtures/main.swift`
- Modify: `Package.swift` (dependency `.package(url: "https://github.com/sbooth/SFBAudioEngine", .upToNextMinor(from: "0.15.0"))` for `Fixtures` only; executable `serevon-fixtures`)
- Test: `Tests/FixturesTests/CorpusTests.swift`

**Interfaces:**
- Consumes: `render`, `writeWAV`, `writeDSF` from Task 4.
- Produces:
  - `enum CorpusFormat: CaseIterable { case wav, aiff, flac, alac, wavpack, ape, mp3, aac, opus, vorbis, dsf }`
  - `func buildCorpus(at directory: URL) throws -> [CorpusFile]`, where `CorpusFile` has `url`, `format`, `sampleRate`, `bitDepth`, `channels`, `frames`.
  - `serevon-fixtures audio --out <dir>` calls `buildCorpus`.
- Corpus contents: a 1 kHz sine, 2 seconds, stereo, at 44.1, 48, 96 and 192 kHz in 16 and 24 bits for each lossless format; 44.1 kHz 16-bit for each lossy format; one 32-bit float WAV at 768 kHz; one DSD64 DSF.

- [ ] **Step 1: Write tests:**
  - `buildCorpus` produces a file for every `CorpusFormat`.
  - Every FLAC, ALAC, WavPack and APE file decodes, through SFBAudioEngine, to exactly the samples of its WAV source.
  - Every lossy file decodes to a frame count within one encoder frame of the source (MP3 1152, AAC 1024, Opus 960 at 48 kHz, Vorbis 2048) after removing priming.
  - The DSF file opens in SFBAudioEngine as DSD at 2822400 Hz.
- [ ] **Step 2: Run the tests.** Expected: fail.
- [ ] **Step 3: Implement `Corpus.swift`** with SFBAudioEngine's `AudioConverter`, and the CLI with plain argument parsing (no ArgumentParser dependency).
- [ ] **Step 4: Run the tests and `scripts/test-build-app.sh`.** Expected: all pass; the app still launches with SFBAudioEngine linked into the package.
- [ ] **Step 5: Commit**: `Encode the test-audio corpus into every v1 format`.

### Task 6: Synthetic 100,000-track library

**Files:**
- Create: `Sources/Fixtures/SyntheticLibrary.swift`
- Modify: `Sources/serevon-fixtures/main.swift`
- Test: `Tests/FixturesTests/SyntheticLibraryTests.swift`

**Interfaces:**
- Consumes: `SplitMix64`, `Corpus` encoding from Task 5.
- Produces:
  - `struct SyntheticTrack: Codable, Equatable { title, artist, albumArtist, album, genre: String; year, trackNumber, discNumber: Int; durationSeconds: Double; format: CorpusFormat; sampleRate, bitDepth: Int; playCount: Int; rating: Int?; dateAdded: Date }`
  - `func syntheticLibrary(count: Int, seed: UInt64) -> [SyntheticTrack]`
  - `func materialize(_ tracks: [SyntheticTrack], at directory: URL) throws`: writes one short tagged FLAC per track under `Album Artist/Album/NN Title.flac`, with file names made safe for APFS.
  - `serevon-fixtures library --count <n> --seed <s> --out <dir> [--files]` writes `library.json`, and the files when `--files` is given.
- Shape: about `count / 12` albums, `count / 60` album artists, 40 genres, years 1950–2026, play counts skewed so a fifth of the tracks hold most plays.

- [ ] **Step 1: Write tests:**
  - Same seed, same output: `syntheticLibrary(count: 1000, seed: 7)` equals itself across two calls, and its first title is pinned as a golden value once implemented.
  - `count: 100_000` returns 100,000 tracks in under 2 seconds in release builds.
  - Hostile metadata is present at least once per 1,000 tracks: empty album artist, a 500-character title, right-to-left text, emoji, combining accents, the same album title under two album artists.
  - `materialize` of 50 tracks writes 50 files whose tags read back through SFBAudioEngine equal the generated values.
- [ ] **Step 2: Run the tests.** Expected: fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the tests.** Expected: pass.
- [ ] **Step 5: Commit**: `Generate a deterministic synthetic library of any size`.

### Task 7: CI build and test

**Files:**
- Modify: `.github/workflows/checks.yml`
- Modify: `CONTRIBUTING.md` (new "Build and test" section), `CHANGELOG.md`

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Add a `build` job** on `macos-15` (GitHub-hosted, free for public repositories), `permissions: contents: read`, checkout pinned by SHA, then `swift build`, `swift test`, `scripts/test-build-app.sh`. On pushes to `main`, upload `build/SEREVON.app` zipped with `actions/upload-artifact` pinned by SHA, kept 14 days. Cache `.build` keyed on `Package.resolved`.
- [ ] **Step 2: Add "Build and test" to CONTRIBUTING.md**: the three commands, and that Xcode is needed only for Instruments.
- [ ] **Step 3: Add the M0 items to CHANGELOG.md under Unreleased.**
- [ ] **Step 4: Verify locally**: the YAML parses, and the three commands pass on this machine. CI itself is verified on the pull request.
- [ ] **Step 5: Commit**: `Build, test and bundle the app on every pull request`.

## Done when

- `swift build`, `swift test` and `scripts/test-build-app.sh` pass on a machine with only the Command Line Tools.
- CI passes on the pull request, and `main` produces a downloadable ad-hoc signed universal `SEREVON.app`.
- `serevon-fixtures audio` and `serevon-fixtures library --count 100000` run and produce the files the tests describe.
