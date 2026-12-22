# Decode with SFBAudioEngine inside Playback

SEREVON decodes audio with [SFBAudioEngine](https://github.com/sbooth/SFBAudioEngine) (MIT), which reads every v1 format, DSF and DSDIFF, frames DoP and converts DSD64 to PCM. Only the Playback module uses it, so replacing it later, for example with a shared engine for an Android app, touches one module.

## Considered options

- Our own decoders: months of work before v1 and a large attack surface for malformed files.
- FFmpeg: broad format support, but no DoP output and a heavier licence and build story.

## Consequences

SFBAudioEngine's own player runs through AVAudioEngine, which can change samples. SEREVON uses its decoders but drives exclusive output itself; see [ADR-0003](0003-two-output-paths.md).
