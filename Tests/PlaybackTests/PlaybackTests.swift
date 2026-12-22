import Testing
import Playback

@Test func moduleIsNamed() {
    #expect(PlaybackModule.name == "Playback")
}

@Test func supportedExtensionsCoverTheV1Formats() {
    #expect(PlaybackModule.supportedPathExtensions.isSuperset(of: ["flac", "dsf", "dff", "ape", "wv", "opus", "mp3"]))
}
