import AVFoundation
import Foundation
import Testing
@testable import Fixtures

private func tmp(_ name: String) -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("serevon-\(UUID().uuidString)-\(name)")
}
private func u16(_ d: Data, _ o: Int) -> Int { Int(d[o]) | Int(d[o + 1]) << 8 }
private func u32(_ d: Data, _ o: Int) -> Int { u16(d, o) | u16(d, o + 2) << 16 }

@Suite struct WAVWriterTests {
    @Test func pcm16Header() throws {
        let url = tmp("a.wav"); defer { try? FileManager.default.removeItem(at: url) }
        try writeWAV([[0, 0.5, -0.5], [0, 0, 0]], sampleRate: 44100, format: .int16, to: url)
        let d = try Data(contentsOf: url)
        #expect(d.count == 56)
        #expect(u16(d, 20) == 1 && u16(d, 32) == 4 && u32(d, 28) == 44100 * 4)
        #expect(u32(d, 4) == 48 && u32(d, 40) == 12)
    }

    @Test func extensible24Header() throws {
        let url = tmp("b.wav"); defer { try? FileManager.default.removeItem(at: url) }
        try writeWAV([[0, 0.5, -0.5], [0, 0, 0]], sampleRate: 48000, format: .int24, to: url)
        let d = try Data(contentsOf: url)
        #expect(d.count == 86)
        #expect(u32(d, 16) == 40 && u16(d, 20) == 0xFFFE && u16(d, 32) == 6 && u32(d, 28) == 48000 * 6)
        #expect(u16(d, 36) == 22 && u16(d, 38) == 24 && u32(d, 40) == 3)
        let pcm: [UInt8] = [1, 0, 0, 0, 0, 0, 0x10, 0, 0x80, 0, 0, 0xaa, 0, 0x38, 0x9b, 0x71]
        #expect(Array(d[44..<60]) == pcm)
    }

    @Test func floatUsesIEEESubformat() throws {
        let url = tmp("c.wav"); defer { try? FileManager.default.removeItem(at: url) }
        try writeWAV([[0.25]], sampleRate: 48000, format: .float32, to: url)
        let d = try Data(contentsOf: url)
        #expect(u16(d, 20) == 0xFFFE && u16(d, 38) == 32 && d[44] == 3 && d.count == 72)
    }

    @Test func roundTrips() throws {
        let sig = try render(.sine(hz: 997, amplitude: 0.9), sampleRate: 48000, channels: 2, frames: 480)
        for fmt in [SampleFormat.int16, .int24, .int32, .float32] {
            let url = tmp("rt.wav"); defer { try? FileManager.default.removeItem(at: url) }
            try writeWAV(sig, sampleRate: 48000, format: fmt, to: url)
            switch fmt {
            case .float32:
                let (f, n) = try read(url, .pcmFormatFloat32)
                #expect(n == 480)
                for c in 0..<2 { #expect((0..<n).allSatisfy { f.floatChannelData![c][$0] == Float(sig[c][$0]) }) }
            case .int16:
                let (f, n) = try read(url, .pcmFormatInt16)
                #expect(n == 480)
                for c in 0..<2 { #expect((0..<n).allSatisfy { Int(f.int16ChannelData![c][$0]) == q(sig[c][$0], 16) }) }
            case .int24:
                let (f, n) = try read(url, .pcmFormatInt32)
                #expect(n == 480)
                for c in 0..<2 { #expect((0..<n).allSatisfy { Int(f.int32ChannelData![c][$0]) >> 8 == q(sig[c][$0], 24) }) }
            case .int32:
                let (f, n) = try read(url, .pcmFormatInt32)
                #expect(n == 480)
                for c in 0..<2 { #expect((0..<n).allSatisfy { Int(f.int32ChannelData![c][$0]) == q(sig[c][$0], 32) }) }
            }
        }
    }

    @Test func oddDataSizeIsPadded() throws {
        let url = tmp("odd.wav"); defer { try? FileManager.default.removeItem(at: url) }
        try writeWAV([[0.5]], sampleRate: 48000, format: .int24, to: url)
        let d = try Data(contentsOf: url)
        #expect(d.count == 72)  // 68 header + 3 data + 1 pad
        #expect(u32(d, 64) == 3 && u32(d, 4) == d.count - 8 && d.last == 0)
    }

    @Test func quantizationByteLiterals() throws {
        let url = tmp("lit.wav"); defer { try? FileManager.default.removeItem(at: url) }
        try writeWAV([[1.0, -1.0, 0.5, -0.5]], sampleRate: 48000, format: .int16, to: url)
        #expect(Array(try Data(contentsOf: url).suffix(8)) == [0xFF, 0x7F, 0x00, 0x80, 0x00, 0x40, 0x00, 0xC0])
        try writeWAV([[1.0, -1.0, 0.5, -0.5]], sampleRate: 48000, format: .int24, to: url)
        #expect(Array(try Data(contentsOf: url).suffix(12)) == [0xFF, 0xFF, 0x7F, 0x00, 0x00, 0x80, 0x00, 0x00, 0x40, 0x00, 0x00, 0xC0])
    }

    @Test func opensSixChannel24Bit() throws {
        let url = tmp("six.wav"); defer { try? FileManager.default.removeItem(at: url) }
        let sig = try render(.sine(hz: 440, amplitude: 0.5), sampleRate: 48000, channels: 6, frames: 100)
        try writeWAV(sig, sampleRate: 48000, format: .int24, to: url)
        let f = try AVAudioFile(forReading: url)
        #expect(f.processingFormat.channelCount == 6 && f.length == 100)
    }

    @Test func rejectsInvalidInput() {
        let url = tmp("bad.wav")
        #expect(throws: FixturesError.self) { try writeWAV([], sampleRate: 48000, format: .int16, to: url) }
        #expect(throws: FixturesError.self) { try writeWAV([[0], [0, 0]], sampleRate: 48000, format: .int16, to: url) }
        #expect(throws: FixturesError.self) { try writeWAV([[0]], sampleRate: 0, format: .int16, to: url) }
    }

    private func q(_ v: Double, _ bits: Int) -> Int {
        let s = Double(sign: .plus, exponent: bits - 1, significand: 1)
        return Int(max(-s, min(s - 1, (v * s).rounded(.toNearestOrAwayFromZero))))
    }
    private func read(_ url: URL, _ cf: AVAudioCommonFormat) throws -> (AVAudioPCMBuffer, Int) {
        let file = try AVAudioFile(forReading: url, commonFormat: cf, interleaved: false)
        let buf = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: buf)
        return (buf, Int(buf.frameLength))
    }
}
