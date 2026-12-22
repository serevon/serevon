import AudioToolbox
import Foundation
import SFBAudioEngine

public struct CorpusFile: Sendable, Equatable {
    public let url: URL
    public let format: CorpusFormat
    public let sampleRate: Int
    public let bitDepth: Int
    public let channels: Int
    public let frames: Int
}

private let seconds = 2
private let channels = 2

/// Encodes a 2 s stereo 1 kHz sine into every v1 format under `directory`, named `<format>-<rate>-<bits>.<ext>`.
public func buildCorpus(at directory: URL) throws -> [CorpusFile] {
    let fm = FileManager.default
    try fm.createDirectory(at: directory, withIntermediateDirectories: true)
    let scratch = fm.temporaryDirectory.appendingPathComponent("serevon-corpus-src-\(UUID().uuidString)")
    try fm.createDirectory(at: scratch, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: scratch) }

    var files: [CorpusFile] = []
    /// Writes the WAV source for one rate/depth into `scratch`, then encodes it to `<format>-<rate>-<bits>.<ext>`.
    func make(_ format: CorpusFormat, _ ext: String, rate: Int, bits: Int, encode: ((URL, URL) throws -> Void)? = nil) throws {
        let frames = rate * seconds
        let sample: SampleFormat = bits == 16 ? .int16 : bits == 24 ? .int24 : .float32
        let src = scratch.appendingPathComponent("src-\(rate)-\(bits).wav")
        if !fm.fileExists(atPath: src.path) {
            let pcm = try render(.sine(hz: 1000, amplitude: 0.5), sampleRate: rate, channels: channels, frames: frames)
            try writeWAV(pcm, sampleRate: rate, format: sample, to: src)
        }
        let dst = directory.appendingPathComponent("\(format.rawValue)-\(rate)-\(bits).\(ext)")
        try? fm.removeItem(at: dst)
        if let encode { try encode(src, dst) } else { try fm.copyItem(at: src, to: dst) }
        files.append(CorpusFile(url: dst, format: format, sampleRate: rate, bitDepth: bits, channels: channels, frames: frames))
    }

    func viaExtension(_ src: URL, _ dst: URL) throws { try AudioConverter.convert(src, to: dst) }
    func coreAudio(fileType: AudioFileTypeID, formatID: AudioFormatID, flags: UInt32 = 0, bits: Int) -> (URL, URL) throws -> Void {
        { src, dst in
            let encoder = try AudioEncoder(url: dst, encoderName: .coreAudio)
            encoder.settings = [
                .coreAudioFileTypeID: NSNumber(value: fileType),
                .coreAudioFormatID: NSNumber(value: formatID),
                .coreAudioFormatFlags: NSNumber(value: flags),
                .coreAudioBitsPerChannel: NSNumber(value: bits),
            ]
            try AudioConverter.convert(src, using: encoder)
        }
    }

    for rate in [44_100, 48_000, 96_000, 192_000] {
        for bits in [16, 24] {
            try make(.wav, "wav", rate: rate, bits: bits)
            try make(.aiff, "aiff", rate: rate, bits: bits, encode: coreAudio(
                fileType: kAudioFileAIFFType, formatID: kAudioFormatLinearPCM,
                flags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked | kAudioFormatFlagIsBigEndian, bits: bits))
            try make(.flac, "flac", rate: rate, bits: bits, encode: viaExtension)
            try make(.alac, "m4a", rate: rate, bits: bits,
                     encode: coreAudio(fileType: kAudioFileM4AType, formatID: kAudioFormatAppleLossless, bits: bits))
            try make(.wavpack, "wv", rate: rate, bits: bits, encode: viaExtension)
            // shortcut: SFBAudioEngine 0.15.0's APE encoder crashes (null pBytesWritten, SFBMonkeysAudioEncoder.mm:71); encode APE again when fixed upstream, see #21
        }
    }
    try make(.mp3, "mp3", rate: 44_100, bits: 16, encode: viaExtension)
    try make(.aac, "m4a", rate: 44_100, bits: 16,
             encode: coreAudio(fileType: kAudioFileM4AType, formatID: kAudioFormatMPEG4AAC, bits: 0))
    try make(.vorbis, "ogg", rate: 44_100, bits: 16, encode: viaExtension)
    try make(.opus, "opus", rate: 48_000, bits: 16, encode: viaExtension) // Opus has no 44.1 kHz mode
    try make(.wav, "wav", rate: 768_000, bits: 32)

    let dsf = directory.appendingPathComponent("dsf-2822400-1.dsf")
    try writeDSF(dsd64Pattern: 1, channels: channels, seconds: Double(seconds), to: dsf)
    files.append(CorpusFile(url: dsf, format: .dsf, sampleRate: 2_822_400, bitDepth: 1, channels: channels, frames: 2_822_400 * seconds))
    return files
}
