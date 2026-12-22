import Foundation

public enum FixturesError: Error, Equatable {
    case invalidInput(String)
}

public enum Signal: Sendable {
    case sine(hz: Double, amplitude: Double)
    /// Exponential sweep from `fromHz` to `toHz` across the rendered frames.
    case sweep(fromHz: Double, toHz: Double, amplitude: Double)
    /// Uniform white noise in [-amplitude, amplitude].
    case noise(seed: UInt64, amplitude: Double)
    case silence
    /// 1.0 at frame 0, then 0.
    case impulse
}

/// One array per channel; every channel holds the same samples.
public func render(_ signal: Signal, sampleRate: Int, channels: Int, frames: Int) throws -> [[Double]] {
    guard channels >= 1, sampleRate >= 1, frames >= 0 else {
        throw FixturesError.invalidInput("channels and sampleRate must be at least 1, frames at least 0")
    }
    let rate = Double(sampleRate)
    var samples = [Double](repeating: 0, count: frames)
    switch signal {
    case let .sine(hz, amp):
        for i in 0..<frames { samples[i] = amp * sin(2 * .pi * hz * Double(i) / rate) }
    case let .sweep(f0, f1, amp):
        let t = Double(frames) / rate
        let k = f1 / f0
        for i in 0..<frames {
            let x = Double(i) / rate
            // Phase of an exponential chirp: 2*pi*f0*T/ln(k) * (k^(x/T) - 1); linear when k == 1.
            let phase = k == 1 ? 2 * .pi * f0 * x : 2 * .pi * f0 * t / log(k) * (pow(k, x / t) - 1)
            samples[i] = amp * sin(phase)
        }
    case let .noise(seed, amp):
        var g = SplitMix64(seed: seed)
        for i in 0..<frames { samples[i] = amp * (Double(g.next() >> 11) / Double(1 << 52) - 1) }
    case .silence:
        break
    case .impulse:
        if frames > 0 { samples[0] = 1 }
    }
    return Array(repeating: samples, count: channels)
}
