import SFBAudioEngine

public enum PlaybackModule {
    public static let name = "Playback"

    /// Every file extension SFBAudioEngine can decode: PCM decoders plus DSD decoders.
    public static var supportedPathExtensions: Set<String> {
        AudioDecoder.supportedPathExtensions.union(DSDDecoder.supportedPathExtensions)
    }
}
