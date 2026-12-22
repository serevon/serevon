import Foundation
import SFBAudioEngine

public struct SyntheticTrack: Codable, Equatable, Sendable {
    public var title, artist, albumArtist, album, genre: String
    public var year, trackNumber, discNumber: Int
    public var durationSeconds: Double
    public var format: CorpusFormat
    public var sampleRate, bitDepth: Int
    public var playCount: Int
    public var rating: Int?
    public var dateAdded: Date
}

private let syllables = ["ka", "lo", "mi", "re", "su", "ven", "tar", "bel", "dor", "fi", "nu", "sha", "qui", "zel", "or", "an",
                         "ty", "gro", "pe", "mar", "sol", "dre", "ix", "ul", "vo", "na", "chi", "bra", "den", "lum"]
private let rtlSyllables = ["שלו", "מור", "קלא", "דבר", "نور", "بحر", "سلا", "كتب"]
private let emoji = ["🎵", "🔥", "🌙", "🎸", "💿", "🚀"]
private let lossy: [CorpusFormat] = [.mp3, .aac, .opus, .vorbis]
private let epochStart: UInt64 = 1_104_537_600 // 2005-01-01T00:00:00Z
private let epochEnd: UInt64 = 1_797_897_600 // 2026-12-22T00:00:00Z

private func word(_ rng: inout SplitMix64, from table: [String] = syllables) -> String {
    let w = (0..<Int.random(in: 2...3, using: &rng)).map { _ in table.randomElement(using: &rng)! }.joined()
    return w.prefix(1).uppercased() + w.dropFirst()
}
private func phrase(_ rng: inout SplitMix64, words: ClosedRange<Int> = 1...4, from table: [String] = syllables) -> String {
    (0..<Int.random(in: words, using: &rng)).map { _ in word(&rng, from: table) }.joined(separator: " ")
}

/// Same `(count, seed)` always gives the same tracks. Every name is invented; hostile metadata sits at fixed offsets
/// (0, 10, 20, 30, 40, 50, 60) of every block of 1,000 tracks.
public func syntheticLibrary(count: Int, seed: UInt64) -> [SyntheticTrack] {
    guard count > 0 else { return [] }
    var rng = SplitMix64(seed: seed)
    let genres = (0..<40).map { "\(word(&rng)) \($0)" } // index suffix keeps all 40 distinct
    let artists = (0..<max(1, count / 60)).map { _ in phrase(&rng, words: 1...2) }
    let albums = (0..<max(1, count / 12)).map { i in
        (title: phrase(&rng), artist: artists[i % artists.count], genre: genres[Int.random(in: 0..<40, using: &rng)],
         year: Int.random(in: 1950...2026, using: &rng), compilation: i % 7 == 6)
    }
    var tracks: [SyntheticTrack] = []
    tracks.reserveCapacity(count)
    for i in 0..<count {
        let a = albums[min(i / 12, albums.count - 1)], n = i % 12 + 1
        let format = CorpusFormat.allCases.randomElement(using: &rng)!
        let (rate, bits): (Int, Int) = lossy.contains(format) ? (44_100, 16)
            : format == .dsf ? (2_822_400, 1)
            : ([44_100, 48_000, 96_000, 192_000].randomElement(using: &rng)!, [16, 24].randomElement(using: &rng)!)
        let u = Double.random(in: 0..<1, using: &rng)
        var t = SyntheticTrack(
            title: phrase(&rng), artist: a.compilation ? artists.randomElement(using: &rng)! : a.artist, albumArtist: a.artist,
            album: a.title, genre: a.genre, year: a.year, trackNumber: n, discNumber: n > 6 && i % 120 < 12 ? 2 : 1,
            durationSeconds: 60 + Double.random(in: 0..<420, using: &rng), format: format, sampleRate: rate, bitDepth: bits,
            playCount: Int(1000 * u * u * u * u * u),
            rating: Bool.random(using: &rng) ? nil : Int.random(in: 1...5, using: &rng),
            dateAdded: Date(timeIntervalSince1970: Double(epochStart + UInt64.random(in: 0...(epochEnd - epochStart), using: &rng))))
        switch i % 1000 {
        case 0: t.albumArtist = ""
        case 10: t.title = String(Array(repeating: phrase(&rng, words: 5...5) + " ", count: 100).joined().prefix(500))
        case 20: t.title = phrase(&rng, words: 2...3, from: rtlSyllables); t.artist = phrase(&rng, words: 1...2, from: rtlSyllables)
        case 30: t.title = "\(phrase(&rng)) \(emoji.randomElement(using: &rng)!)"
        case 40: t.title = "\(phrase(&rng)) Cafe\u{301} Nin\u{303}o" // decomposed accents
        case 50, 60: t.album = "Twin \(i / 1000)"; t.albumArtist = i % 1000 == 50 ? "Twin Artist A" : "Twin Artist B"
        default: break
        }
        tracks.append(t)
    }
    return tracks
}

func encodeLibrary(_ tracks: [SyntheticTrack]) throws -> Data {
    let enc = JSONEncoder()
    enc.outputFormatting = [.sortedKeys, .prettyPrinted]
    enc.dateEncodingStrategy = .iso8601
    return try enc.encode(tracks)
}

/// One path component safe for APFS: no "/" or ":", no control characters, never empty, "." or "..", never a leading ".",
/// and `prefix + result + suffix` is at most 255 UTF-8 bytes (cut on a Character boundary).
private func safeComponent(_ s: String, prefix: String = "", suffix: String = "") -> String {
    var chars = s.map { $0 == "/" || $0 == ":" ? "_" : $0 }.filter { !$0.unicodeScalars.contains { $0.properties.generalCategory == .control } }
    if chars.isEmpty || chars == ["."] || chars == [".", "."] { chars = ["_"] }
    if prefix.isEmpty, chars[0] == "." { chars[0] = "_" }
    let budget = 255 - prefix.utf8.count - suffix.utf8.count
    var out = String(chars)
    while out.utf8.count > budget { out.removeLast() }
    return prefix + out + suffix
}

/// `<Album Artist>/<Album>/<NN> <Title>.flac`, with " (2)", " (3)" ... before the extension on a collision.
/// Collisions compare case- and normalisation-insensitively, as default APFS does.
func relativePaths(for tracks: [SyntheticTrack]) -> [String] {
    var used = Set<String>()
    return tracks.map { t in
        let dir = safeComponent(t.albumArtist) + "/" + safeComponent(t.album) + "/"
        let nn = String(format: "%02d ", t.trackNumber)
        for n in 1... {
            let file = safeComponent(t.title, prefix: nn, suffix: (n == 1 ? "" : " (\(n))") + ".flac")
            if used.insert((dir + file).decomposedStringWithCanonicalMapping.lowercased()).inserted { return dir + file }
        }
        fatalError("unreachable")
    }
}

/// Writes one tagged FLAC per track under `directory`. Every file is a copy of one 0.1 s stereo 16-bit 44.1 kHz FLAC, so
/// its real duration, format, sample rate and bit depth do not match the track's `durationSeconds`, `format`,
/// `sampleRate` and `bitDepth`: only the tags carry the generated values.
public func materialize(_ tracks: [SyntheticTrack], at directory: URL) throws {
    let fm = FileManager.default
    let scratch = fm.temporaryDirectory.appendingPathComponent("serevon-lib-src-\(UUID().uuidString)")
    try fm.createDirectory(at: scratch, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: scratch) }
    let wav = scratch.appendingPathComponent("src.wav"), base = scratch.appendingPathComponent("base.flac")
    try writeWAV(try render(.sine(hz: 1000, amplitude: 0.5), sampleRate: 44_100, channels: 2, frames: 4410),
                 sampleRate: 44_100, format: .int16, to: wav)
    try AudioConverter.convert(wav, to: base)
    for (t, path) in zip(tracks, relativePaths(for: tracks)) {
        let dst = directory.appendingPathComponent(path)
        try fm.createDirectory(at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.copyItem(at: base, to: dst)
        let file = try AudioFile(readingPropertiesAndMetadataFrom: dst)
        file.metadata.title = t.title
        file.metadata.artist = t.artist
        file.metadata.albumArtist = t.albumArtist
        file.metadata.albumTitle = t.album
        file.metadata.genre = t.genre
        file.metadata.releaseDate = String(t.year)
        file.metadata.trackNumber = t.trackNumber
        file.metadata.discNumber = t.discNumber
        try file.writeMetadata()
    }
}

public func writeLibraryJSON(_ tracks: [SyntheticTrack], to url: URL) throws {
    try encodeLibrary(tracks).write(to: url)
}
