# Send audio through two output paths: shared and exclusive

Shared mode plays through AVAudioEngine so SEREVON coexists with other apps, AirPlay and Bluetooth. Exclusive mode bypasses it and renders straight into a Core Audio IOProc on the device, with hog mode taken and the device rate set to each track's native rate, because AVAudioEngine's mixer can resample and scale samples, which breaks bit-perfect playback and DoP. Both are sessions of the one `Output` module, which picks the session from each device's mode, so Playback does not know which is in use.

## Considered options

- AVAudioEngine only: simpler, but cannot guarantee bit-perfect output or keep DoP markers intact.
- Core Audio IOProc only: bit-perfect everywhere, but AirPlay and Bluetooth do not offer exclusive access, and taking the device silences every other app on it.
