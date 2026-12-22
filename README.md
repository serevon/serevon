# SEREVON

A native macOS music player for people who own their music and care how it sounds.

SEREVON v1 will play your files bit-perfect, switch your DAC to each track's native rate, send DSD through DoP, and show the signal path so you always know what you are hearing. It is designed for libraries of 100,000 tracks, imports your Apple Music library with its play history, and runs its parametric equalizer in exclusive mode too.

> **Status: design.** There is no app to download yet. The v1 design is in [RFC-0001](docs/rfc/0001-serevon-v1.md); progress is on the [project board](https://github.com/orgs/serevon/projects/1).

## What v1 will do

| Area | Features |
|---|---|
| Sound | Exclusive mode, rate switching, bit-perfect output, DSD through DoP, gapless playback, ReplayGain, CUE sheets |
| Formats | FLAC, ALAC, WAV, AIFF, APE, WavPack, MP3, AAC, Opus, Ogg Vorbis, DSF, DFF; PCM up to 32-bit and 768 kHz |
| Equalizer | Up to 20 parametric filters, headphone profiles from AutoEq, a preset per output device |
| Library | Source folders kept in step, column browser, search as you type, smart playlists, batch tag editing |
| Import | Tracks, playlists and play history from Apple Music |
| Mac | Native AppKit interface, Now Playing and media keys, VoiceOver and full keyboard control, no telemetry |

## Documents

| Document | What it covers |
|---|---|
| [RFC-0001](docs/rfc/0001-serevon-v1.md) | The v1 design: problem, goals, scope, build order |
| [Architecture](docs/architecture.md) | Modules, interfaces, threads, the signal path |
| [Decisions](docs/adr/README.md) | Decisions that are hard to reverse, and why |
| [Glossary](GLOSSARY.md) | The words the project uses |
| [Research](docs/research/2026-12-22-mac-player-gaps.md) | What Mac listeners lack today |

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) before your first issue or pull request. Questions go to [Discussions](https://github.com/serevon/serevon/discussions). Security problems go through [SECURITY.md](SECURITY.md). Everyone follows the [Code of Conduct](CODE_OF_CONDUCT.md).

## Licence

SEREVON is free software under the [GNU General Public License v3.0](LICENSE). The name, logo and mascot are covered by the [trademark policy](TRADEMARKS.md).
