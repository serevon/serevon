import Foundation
import SFBAudioEngine
import Testing
@testable import Fixtures

private func hasScalar(_ s: String, _ test: (Unicode.Scalar) -> Bool) -> Bool { s.unicodeScalars.contains(where: test) }

@Suite struct SyntheticLibraryTests {
    @Test func sameSeedSameLibrary() {
        #expect(syntheticLibrary(count: 1000, seed: 7) == syntheticLibrary(count: 1000, seed: 7))
        #expect(syntheticLibrary(count: 1000, seed: 7) != syntheticLibrary(count: 1000, seed: 8))
    }

    @Test func goldenFirstTitle() {
        #expect(syntheticLibrary(count: 1000, seed: 7)[0].title == "Chika")
    }

    @Test func noAlbumRepeatsATrackNumber() {
        let lib = syntheticLibrary(count: 100, seed: 1) // 100 is not a multiple of 12: the last album is short
        let keys = lib.map { "\($0.album)|\($0.albumArtist)|\($0.discNumber)|\($0.trackNumber)" }
        #expect(Set(keys).count == keys.count)
    }

    @Test func shape() {
        let lib = syntheticLibrary(count: 6000, seed: 3)
        #expect(lib.count == 6000)
        #expect(Set(lib.map(\.album)).count > 6000 / 12 / 2)
        #expect(Set(lib.map(\.albumArtist)).count > 6000 / 60 / 2)
        #expect(Set(lib.map(\.genre)).count == 40)
        #expect(lib.allSatisfy { (1950...2026).contains($0.year) && $0.rating.map { (1...5).contains($0) } ?? true })
        let lo = Date(timeIntervalSince1970: 1_104_537_600), hi = Date(timeIntervalSince1970: 1_797_897_600)
        #expect(lib.allSatisfy { $0.dateAdded >= lo && $0.dateAdded <= hi })
        for t in lib {
            switch t.format {
            case .mp3, .aac, .opus, .vorbis: #expect(t.sampleRate == 44_100 && t.bitDepth == 16)
            case .dsf: #expect(t.sampleRate == 2_822_400 && t.bitDepth == 1)
            default: #expect([44_100, 48_000, 96_000, 192_000].contains(t.sampleRate) && [16, 24].contains(t.bitDepth))
            }
        }
    }

    @Test func playCountsAreSkewed() {
        let plays = syntheticLibrary(count: 10_000, seed: 1).map(\.playCount).sorted(by: >)
        #expect(plays.prefix(2000).reduce(0, +) * 10 >= plays.reduce(0, +) * 6)
    }

    @Test func hostileMetadataInEveryBlock() {
        let lib = syntheticLibrary(count: 5000, seed: 11)
        for start in stride(from: 0, to: 5000, by: 1000) {
            let block = lib[start..<start + 1000]
            #expect(block.contains { $0.albumArtist.isEmpty })
            #expect(block.contains { $0.title.count == 500 })
            #expect(block.contains { hasScalar($0.title) { (0x0590...0x06FF).contains($0.value) } })
            #expect(block.contains { hasScalar($0.title) { $0.properties.isEmojiPresentation } })
            #expect(block.contains { hasScalar($0.title) { (0x0300...0x036F).contains($0.value) } })
            var artistsByAlbum: [String: Set<String>] = [:]
            for t in block where !t.albumArtist.isEmpty { artistsByAlbum[t.album, default: []].insert(t.albumArtist) }
            #expect(artistsByAlbum.values.contains { $0.count >= 2 })
        }
    }

    @Test func hundredThousandTracksAreFast() {
        let t0 = ContinuousClock.now
        let lib = syntheticLibrary(count: 100_000, seed: 1)
        let elapsed = ContinuousClock.now - t0
        #expect(lib.count == 100_000)
        #if DEBUG
        #expect(elapsed < .seconds(15))
        #else
        #expect(elapsed < .seconds(2))
        #endif
    }

    private func track(title: String, albumArtist: String = "Artist", album: String = "Album", n: Int = 1) -> SyntheticTrack {
        SyntheticTrack(title: title, artist: albumArtist, albumArtist: albumArtist, album: album, genre: "G", year: 2000,
                       trackNumber: n, discNumber: 1, durationSeconds: 1, format: .flac, sampleRate: 44_100, bitDepth: 16,
                       playCount: 0, rating: nil, dateAdded: Date(timeIntervalSince1970: 0))
    }

    @Test func longTitleFitsAPFS() throws {
        let path = relativePaths(for: [track(title: String(repeating: "é", count: 500))])[0]
        let name = try #require(path.split(separator: "/").last)
        #expect(name.utf8.count <= 255 && name.hasSuffix(".flac") && name.hasPrefix("01 "))
    }

    @Test func separatorsAreReplaced() {
        let path = relativePaths(for: [track(title: "AC/DC: Live\u{7}", albumArtist: "", album: ".."), track(title: ".hidden", n: 2)])
        #expect(path[0] == "_/_/01 AC_DC_ Live.flac")
        #expect(path[1] == "Artist/Album/02 .hidden.flac")
    }

    @Test func collisionGetsSuffix() {
        let p = relativePaths(for: [track(title: "Same"), track(title: "Same"), track(title: "same"), track(title: "Same")])
        #expect(p == ["Artist/Album/01 Same.flac", "Artist/Album/01 Same (2).flac", "Artist/Album/01 same (3).flac", "Artist/Album/01 Same (4).flac"])
    }

    @Test func materializeWritesReadableTags() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("serevon-lib-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let lib = Array(syntheticLibrary(count: 50, seed: 5))
        try materialize(lib, at: dir)
        let paths = relativePaths(for: lib)
        for (t, p) in zip(lib, paths) {
            let file = try AudioFile(readingPropertiesAndMetadataFrom: dir.appendingPathComponent(p))
            let m = file.metadata
            #expect(m.title == t.title && m.artist == t.artist && (m.albumArtist ?? "") == t.albumArtist)
            #expect(m.albumTitle == t.album && m.genre == t.genre)
            #expect(m.trackNumber == t.trackNumber && m.discNumber == t.discNumber)
            #expect(m.releaseDate == String(t.year))
        }
        let count = try #require(FileManager.default.enumerator(atPath: dir.path)).allObjects.compactMap { $0 as? String }.filter { $0.hasSuffix(".flac") }.count
        #expect(count == 50)
    }

    @Test func libraryJSONIsByteIdentical() throws {
        #expect(try encodeLibrary(syntheticLibrary(count: 500, seed: 9)) == encodeLibrary(syntheticLibrary(count: 500, seed: 9)))
    }
}
