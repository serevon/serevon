import Foundation
import Testing
@testable import Fixtures

private func u32(_ d: Data, _ o: Int) -> Int { (0..<4).reduce(0) { $0 | Int(d[o + $1]) << (8 * $1) } }

@Suite struct DSFWriterTests {
    @Test func headerAndBlockLayout() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("serevon-\(UUID().uuidString).dsf")
        defer { try? FileManager.default.removeItem(at: url) }
        try writeDSF(dsd64Pattern: 5, channels: 2, seconds: 0.01, to: url)
        let d = try Data(contentsOf: url)
        let samples = Int(0.01 * 2_822_400)
        let blocks = (samples + 8 * 4096 - 1) / (8 * 4096)
        #expect(String(decoding: d[0..<4], as: UTF8.self) == "DSD ")
        #expect(u32(d, 4) == 28 && u32(d, 12) == d.count && u32(d, 20) == 0)
        #expect(String(decoding: d[28..<32], as: UTF8.self) == "fmt ")
        #expect(u32(d, 32) == 52 && u32(d, 40) == 1 && u32(d, 44) == 0)
        #expect(u32(d, 48) == 2 && u32(d, 52) == 2 && u32(d, 56) == 2_822_400)
        #expect(u32(d, 60) == 1 && u32(d, 64) == samples && u32(d, 72) == 4096 && u32(d, 76) == 0)
        #expect(String(decoding: d[80..<84], as: UTF8.self) == "data")
        #expect(u32(d, 84) == 12 + blocks * 2 * 4096)
        #expect(d.count == 92 + blocks * 2 * 4096)
        // channel 0 first block starts with SplitMix64(5) bytes, little-endian
        var g = SplitMix64(seed: 5); var w = g.next()
        for i in 0..<8 { #expect(d[92 + i] == UInt8(truncatingIfNeeded: w)); w >>= 8 }
    }

    @Test func twoBlocksChannelsAndZeroPadding() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("serevon-\(UUID().uuidString).dsf")
        defer { try? FileManager.default.removeItem(at: url) }
        try writeDSF(dsd64Pattern: 9, channels: 2, seconds: 0.012, to: url)
        let d = try Data(contentsOf: url)
        let samples = u32(d, 64)
        #expect(samples == 33868 && samples % 8 == 4)  // 4234 valid bytes, two blocks, partial last byte
        func stream(_ seed: UInt64, _ n: Int) -> [UInt8] {
            var g = SplitMix64(seed: seed)
            return (0..<n).flatMap { _ in var w = g.next(); return (0..<8).map { _ in defer { w >>= 8 }; return UInt8(truncatingIfNeeded: w) } }
        }
        let c0 = stream(9, 600), c1 = stream(10, 600)
        #expect(Array(d[(92 + 4096)..<(92 + 4096 + 16)]) == Array(c1[0..<16]))
        #expect(Array(d[(92 + 8192)..<(92 + 8192 + 16)]) == Array(c0[4096..<4112]))
        let last = 92 + 8192 + 137
        #expect(d[last] == c0[4233] & 0x0F)
        #expect(d[(last + 1)..<(92 + 8192 + 4096)].allSatisfy { $0 == 0 })
        let last1 = 92 + 3 * 4096 + 137
        #expect(d[last1] == c1[4233] & 0x0F)
        #expect(d[(last1 + 1)..<(92 + 4 * 4096)].allSatisfy { $0 == 0 })
    }

    @Test func rejectsInvalidInput() {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("bad3.dsf")
        #expect(throws: FixturesError.self) { try writeDSF(dsd64Pattern: 1, channels: 3, seconds: 1, to: u) }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("bad.dsf")
        #expect(throws: FixturesError.self) { try writeDSF(dsd64Pattern: 1, channels: 0, seconds: 1, to: url) }
        #expect(throws: FixturesError.self) { try writeDSF(dsd64Pattern: 1, channels: 2, seconds: 0, to: url) }
    }
}
