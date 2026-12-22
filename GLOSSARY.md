# SEREVON glossary

The words SEREVON uses in code, docs, issues and the interface. One concept, one word.

## Music

**Track**:
One piece of audio the listener can play, with its own title and position in an album.
_Avoid_: song, file, item

**Album**:
A set of tracks released together, identified by album title and album artist.
_Avoid_: record, release

**Album artist**:
The artist an album is filed under, which can differ from each track's artist.
_Avoid_: main artist

**Region**:
A track that occupies only part of an audio file, as described by a CUE sheet.
_Avoid_: sub-track, virtual track

**CUE sheet**:
A text file that splits one audio file into regions with their own titles and timings.
_Avoid_: cue file, index file

## Library

**Library**:
Everything SEREVON knows about the listener's music: tracks, albums, playlists and play history.
_Avoid_: collection, database, catalogue

**Offline**:
A track whose volume is not mounted; it keeps its place and play history until the volume returns.
_Avoid_: unavailable

**Missing**:
A track whose file is gone from a mounted volume.
_Avoid_: broken, dead

**Search as you type**:
Narrowing the visible tracks with every keystroke in the search field.
_Avoid_: filter (that word belongs to the equalizer), live filter

**Source folder**:
A folder the listener has added; SEREVON keeps the library in step with its contents.
_Avoid_: watched folder, music folder, location

**Playlist**:
A named, ordered list of tracks the listener builds by hand.
_Avoid_: list, mix

**Smart playlist**:
A playlist whose tracks are chosen by rules and change as the library changes.
_Avoid_: dynamic playlist, auto playlist, smart list

**Play history**:
The per-track record of play count, skip count, last played, date added and rating.
_Avoid_: stats, statistics, metadata

**Import**:
Bringing an existing library, with its playlists and play history, from Apple Music or iTunes into SEREVON.
_Avoid_: migration, sync

## Playback

**Queue**:
The ordered tracks SEREVON plays next.
_Avoid_: up next, now playing list

**Gapless**:
Playing consecutive tracks with no silence or click between them.
_Avoid_: seamless

**ReplayGain**:
Stored loudness values used to play tracks or albums at a consistent volume without changing their files.
_Avoid_: volume leveling, normalization, sound check

## Sound and output

**PCM**:
Audio stored as a sequence of numeric samples at a sample rate and bit depth.

**DSD**:
Audio stored as a 1-bit stream at a very high rate, as in `.dsf` and `.dff` files.
_Avoid_: SACD audio, DSF (a container, not the format)

**DoP**:
DSD sent to a DAC disguised as PCM, which the DAC unpacks back into DSD.
_Avoid_: DSD over USB, native DSD

**Output device**:
The hardware SEREVON sends audio to: a DAC, the Mac's speakers, headphones, an AirPlay or Bluetooth device.
_Avoid_: sound card, audio interface, endpoint

**Shared mode**:
The output mode in which SEREVON plays alongside other apps through macOS's mixer.
_Avoid_: normal mode, mixed mode

**Exclusive mode**:
The output mode in which SEREVON takes sole control of the output device, so no other app can play through it.
_Avoid_: direct mode. "Hog mode" is Core Audio's name for the mechanism; use it only when describing that API.

**Integer format**:
A device stream format that carries integer samples straight to the DAC, needed for bit-perfect 32-bit integer playback; few drivers offer it.
_Avoid_: integer mode

**Native rate**:
The sample rate a track was recorded at.
_Avoid_: original rate, source rate

**Rate switching**:
Changing the output device's sample rate to each track's native rate before it plays.
_Avoid_: auto sample rate, frequency switching

**Bit-perfect**:
Playback in which the output device receives exactly the samples stored in the file.
_Avoid_: lossless output, audiophile mode

**Signal path**:
The listener-facing account of every step between the file and the output device, and whether each step changes the samples.
_Avoid_: audio chain, pipeline

## Test data

**Fixture**:
A generated or checked-in input for a test, such as a test audio file or a synthetic library.
_Avoid_: mock data, sample

**Corpus**:
The set of generated test audio files, one per v1 format, written by `serevon-fixtures audio`.
_Avoid_: test files

**Synthetic library**:
A deterministic library of invented tracks of any size, written by `serevon-fixtures library` for performance and import tests. The Import module's `FixtureSource` reads a checked-in library, not this output.
_Avoid_: fake library, dummy data

## Equalizer

**Equalizer**:
SEREVON's adjustable tone control, made of parametric filters applied before the output device.
_Avoid_: EQ engine, DSP chain

**Filter**:
One equalizer band: a type (peak, low shelf, high shelf, low pass, high pass), frequency, gain and Q.
_Avoid_: band, node

**Preamp**:
The gain applied before the filters to leave room for boosts without clipping.
_Avoid_: pre-gain, headroom

**Preset**:
A saved set of filters and a preamp, with a name.
_Avoid_: profile, curve

**Headphone profile**:
A preset generated from measurements of a specific headphone model, such as an AutoEq result.
_Avoid_: AutoEq preset, correction curve
