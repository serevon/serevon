import Testing
@testable import Fixtures

@Suite struct SignalTests {
    @Test func splitMixGoldenValues() {
        var a = SplitMix64(seed: 1)
        #expect(a.next() == 0x910A2DEC89025CC1)
        var b = SplitMix64(seed: 0)
        #expect(b.next() == 0xE220A8397B1DCDAF)
    }

    @Test func sinePeakAndChannelsEqual() throws {
        let out = try render(.sine(hz: 1000, amplitude: 0.5), sampleRate: 48000, channels: 2, frames: 48)
        #expect(out.count == 2 && out[0].count == 48 && out[0] == out[1])
        #expect(abs(out[0].map { abs($0) }.max()! - 0.5) < 1e-9)
    }

    @Test func impulseSilenceNoiseSweep() throws {
        let imp = try render(.impulse, sampleRate: 8000, channels: 1, frames: 4)
        #expect(imp[0] == [1, 0, 0, 0])
        let sil = try render(.silence, sampleRate: 8000, channels: 1, frames: 4)
        #expect(sil[0] == [0, 0, 0, 0])
        let n1 = try render(.noise(seed: 7, amplitude: 0.25), sampleRate: 8000, channels: 2, frames: 1000)
        let n2 = try render(.noise(seed: 7, amplitude: 0.25), sampleRate: 8000, channels: 2, frames: 1000)
        #expect(n1 == n2 && n1[0] == n1[1])
        #expect(n1[0].allSatisfy { abs($0) <= 0.25 } && n1[0].contains { abs($0) > 0.2 })
        let sw = try render(.sweep(fromHz: 100, toHz: 1000, amplitude: 0.9), sampleRate: 48000, channels: 1, frames: 4800)
        #expect(sw[0].allSatisfy { abs($0) <= 0.9 } && sw[0][0] == 0)
    }

    @Test func rejectsInvalidInput() {
        #expect(throws: FixturesError.self) { try render(.silence, sampleRate: 48000, channels: 0, frames: 1) }
        #expect(throws: FixturesError.self) { try render(.silence, sampleRate: 0, channels: 1, frames: 1) }
    }
}
