import AVFAudio
import Foundation
import SFBAudioEngine
import Testing
@testable import Fixtures

/// Built once per test run; every test shares the result.
private enum Shared {
    static let corpus: Result<[CorpusFile], Error> = Result {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("serevon-corpus-tests-\(ProcessInfo.processInfo.processIdentifier)")
        try? FileManager.default.removeItem(at: dir) // per-process path: parallel runs must not delete each other's files
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return try buildCorpus(at: dir)
    }
}
private func corpus() throws -> [CorpusFile] { try Shared.corpus.get() }

private struct Decoded: Equatable {
    var sampleRate: Double
    var channels: [[Int32]]
    var frames: Int { channels.first?.count ?? 0 }
}

/// Decodes through SFBAudioEngine, normalises to Float32 with AVAudioConverter (exact for up to 24-bit), then scales
/// back to integers: the comparison itself is in the integer domain.
private func decode(_ url: URL, bits: Int) throws -> Decoded {
    let decoder = try AudioDecoder(url: url)
    try decoder.open()
    let src = decoder.processingFormat
    let dst = try #require(AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: src.sampleRate, channels: src.channelCount, interleaved: false))
    let converter = try #require(AVAudioConverter(from: src, to: dst))
    let inBuf = try #require(AVAudioPCMBuffer(pcmFormat: src, frameCapacity: 8192))
    let outBuf = try #require(AVAudioPCMBuffer(pcmFormat: dst, frameCapacity: 8192))
    var out = [[Int32]](repeating: [], count: Int(src.channelCount))
    let scale = Float(1 << (bits - 1))
    let asbd = src.streamDescription.pointee
    let highAligned = src.commonFormat == .otherFormat && asbd.mBytesPerFrame == (src.isInterleaved ? 4 * asbd.mChannelsPerFrame : 4)
    while true {
        try decoder.decode(into: inBuf, length: 8192)
        if inBuf.frameLength == 0 { break }
        if highAligned {
            // AVAudioConverter garbles integers held high-aligned in 4 bytes, so unpack them by hand.
            let list = UnsafeMutableAudioBufferListPointer(inBuf.mutableAudioBufferList)
            for c in out.indices {
                let p = try #require(list[src.isInterleaved ? 0 : c].mData).assumingMemoryBound(to: Int32.self)
                let (base, stride) = src.isInterleaved ? (c, out.count) : (0, 1)
                out[c] += (0..<Int(inBuf.frameLength)).map { p[base + $0 * stride] >> Int32(32 - bits) }
            }
            continue
        }
        try converter.convert(to: outBuf, from: inBuf)
        let p = try #require(outBuf.floatChannelData)
        for c in out.indices { out[c] += (0..<Int(outBuf.frameLength)).map { Int32((p[c][$0] * scale).rounded()) } }
    }
    return Decoded(sampleRate: src.sampleRate, channels: out)
}

private let lossless: [CorpusFormat] = [.flac, .alac, .wavpack, .aiff]

@Test func everyFormatAppears() throws {
    // APE is not encoded: SFBAudioEngine 0.15.0 encoder crash, see #21.
    #expect(Set(try corpus().map(\.format)) == Set(CorpusFormat.allCases).subtracting([.ape]))
}

@Test func losslessFilesDecodeToTheWAVSourceSamples() throws {
    let files = try corpus()
    var checked = 0
    for f in files where lossless.contains(f.format) {
        let source = try #require(files.first { $0.format == .wav && $0.sampleRate == f.sampleRate && $0.bitDepth == f.bitDepth })
        let want = try decode(source.url, bits: f.bitDepth)
        let got = try decode(f.url, bits: f.bitDepth)
        #expect(want.frames == f.frames && got == want, "\(f.url.lastPathComponent)")
        checked += 1
    }
    #expect(checked == lossless.count * 8)
}

@Test func lossyFilesDecodeWithinTenthOfASecondOfTwoSeconds() throws {
    let lossy = try corpus().filter { [.mp3, .aac, .opus, .vorbis].contains($0.format) }
    #expect(lossy.count == 4)
    for f in lossy {
        let d = try decode(f.url, bits: 16)
        #expect(abs(Double(d.frames) / d.sampleRate - 2) < 0.1, "\(f.url.lastPathComponent)")
    }
}

@Test func floatWAVAt768kHzIsPresent() throws {
    let f = try #require(try corpus().first { $0.sampleRate == 768_000 })
    #expect(f.format == .wav && f.bitDepth == 32 && f.frames == 1_536_000)
}

@Test func dsfOpensAsDSD64() throws {
    let f = try #require(try corpus().first { $0.format == .dsf })
    let decoder = try DSDDecoder(url: f.url)
    try decoder.open()
    #expect(decoder.sourceFormat.sampleRate == 2_822_400)
}
