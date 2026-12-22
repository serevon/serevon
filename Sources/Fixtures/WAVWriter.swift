import Foundation

public enum SampleFormat: Sendable { case int16, int24, int32, float32 }

private func le<T: FixedWidthInteger>(_ v: T, _ n: Int) -> [UInt8] {
    (0..<n).map { UInt8(truncatingIfNeeded: v >> (8 * $0)) }
}

public func writeWAV(_ channels: [[Double]], sampleRate: Int, format: SampleFormat, to url: URL) throws {
    guard let first = channels.first, sampleRate >= 1, channels.allSatisfy({ $0.count == first.count }) else {
        throw FixturesError.invalidInput("need at least one channel of equal length and sampleRate >= 1")
    }
    let n = channels.count, frames = first.count
    let bits: Int
    switch format {
    case .int16: bits = 16
    case .int24: bits = 24
    case .int32, .float32: bits = 32
    }
    let width = bits / 8
    let extensible = n > 2 || bits > 16
    let mask: UInt32 = switch n { case 1: 0x4; case 2: 0x3; case 6: 0x3F; default: 0 }

    var d = Data("RIFF".utf8)
    let fmtSize = extensible ? 40 : 16
    let dataSize = frames * n * width
    d += le(UInt32(4 + 8 + fmtSize + 8 + dataSize + dataSize % 2), 4)
    d += Data("WAVEfmt ".utf8) + le(UInt32(fmtSize), 4)
    d += le(UInt16(extensible ? 0xFFFE : 1), 2) + le(UInt16(n), 2) + le(UInt32(sampleRate), 4)
    d += le(UInt32(sampleRate * n * width), 4) + le(UInt16(n * width), 2) + le(UInt16(bits), 2)
    if extensible {
        // cbSize 22, wValidBitsPerSample, channel mask, then the subformat GUID.
        d += le(UInt16(22), 2) + le(UInt16(bits), 2) + le(mask, 4)
        d += le(UInt16(format == .float32 ? 3 : 1), 2)
        d += [0, 0, 0, 0, 0x10, 0, 0x80, 0, 0, 0xaa, 0, 0x38, 0x9b, 0x71]
    }
    d += Data("data".utf8) + le(UInt32(dataSize), 4)
    for i in 0..<frames {
        for c in channels {
            if format == .float32 {
                d += le(Float(c[i]).bitPattern, 4)
            } else {
                let scale = Double(sign: .plus, exponent: bits - 1, significand: 1)
                let q = max(-scale, min(scale - 1, (c[i] * scale).rounded(.toNearestOrAwayFromZero)))
                d += le(Int64(q), width)
            }
        }
    }
    if dataSize % 2 == 1 { d.append(0) }
    try d.write(to: url, options: .atomic)
}
