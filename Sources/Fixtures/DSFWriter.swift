import Foundation

private func le<T: FixedWidthInteger>(_ v: T, _ n: Int) -> [UInt8] {
    (0..<n).map { UInt8(truncatingIfNeeded: v >> (8 * $0)) }
}

/// DSD64 stereo/mono DSF 1.01 file. Channel `c` carries SplitMix64 bytes seeded with `seed + c`
/// (first sample in the least significant bit); the last block is zero padded.
public func writeDSF(dsd64Pattern seed: UInt64, channels: Int, seconds: Double, to url: URL) throws {
    guard (1...6).contains(channels), seconds > 0, seconds.isFinite else {
        throw FixturesError.invalidInput("channels must be 1...6 and seconds > 0")
    }
    let rate = 2_822_400, block = 4096
    let samples = Int(seconds * Double(rate))
    guard samples >= 1 else { throw FixturesError.invalidInput("duration is shorter than one sample") }
    let validBytes = (samples + 7) / 8
    let blocks = (validBytes + block - 1) / block
    let dataBytes = blocks * block * channels
    let total = 92 + dataBytes

    var d = Data("DSD ".utf8)
    d += le(UInt64(28), 8) + le(UInt64(total), 8) + le(UInt64(0), 8)
    d += Data("fmt ".utf8) + le(UInt64(52), 8)
    d += le(UInt32(1), 4) + le(UInt32(0), 4) + le(UInt32(channels == 1 ? 1 : 2), 4) + le(UInt32(channels), 4)
    d += le(UInt32(rate), 4) + le(UInt32(1), 4) + le(UInt64(samples), 8) + le(UInt32(block), 4) + le(UInt32(0), 4)
    d += Data("data".utf8) + le(UInt64(12 + dataBytes), 8)

    let streams: [[UInt8]] = (0..<channels).map { c in
        var g = SplitMix64(seed: seed &+ UInt64(c))
        var s = [UInt8](repeating: 0, count: blocks * block)
        for i in 0..<validBytes {
            if i % 8 == 0 { s.withUnsafeMutableBytes { $0.storeBytes(of: g.next().littleEndian, toByteOffset: i, as: UInt64.self) } }
        }
        return s
    }
    for b in 0..<blocks { for s in streams { d += s[b * block..<(b + 1) * block] } }
    try d.write(to: url, options: .atomic)
}
