# Research: gaps in macOS music players (22 Dec 2026)

Decision: build a native macOS music player for audiophiles and music collectors. Mac first; Android (Poweramp-style) later.

## What exists

| Need | Apps | What's missing |
|---|---|---|
| Audiophile playback (bit-perfect, DSD, exclusive/hog mode) | Colibri ($20), Fidelia ($100), Pine Player Pro, Audirvana ($80/yr), Sonora, PurePlayer | Weak library and tagging, little customization |
| Library power (foobar2000 / MusicBee style) | Swinsian, foobar2000 for Mac | Weak audio engine; foobar2000 for Mac has no components; MusicBee has no Mac version |
| Equalizer | eqMac, SoundSource ($49), TuningMac, TONO | Separate app with a virtual audio driver: breaks bit-perfect and sample-rate switching |
| Built in | Apple Music | No DSD, no automatic sample-rate switching (people use LosslessSwitcher), macOS has no system-wide EQ |

## Gaps

1. No app does all three: audiophile engine + MusicBee-level library + real parametric EQ with AutoEq.
2. EQ and bit-perfect clash. An in-player EQ can run at each track's native rate and still hold the DAC in hog mode; a system EQ through a virtual device cannot.
3. No foobar2000-style customization on Mac (panels, columns, components).
4. Price: good tools are subscriptions or $50–$100 each; no free open-source app does it all.
5. Switching cost: no alternative imports an Apple Music library with play counts, ratings, Date Added and playlists. This keeps people stuck on Apple Music.

## User complaints (Hacker News, Audirvana forum)

| Complaint | App |
|---|---|
| Randomly locks up the whole Mac | Apple Music |
| Opens itself on Bluetooth connect, cannot be deleted | Apple Music |
| Cannot move Date Added, play counts, ratings to another player | Apple Music → any |
| Albums show as one track: CUE sheet support missing | indie players |
| No volume leveling (ReplayGain) | indie players |
| No iTunes-style column browser; want an Excel-like list that filters as you type | indie players |
| No smart playlists with nested rules | indie players |
| Not updated in years (beta only) | Swinsian |
| Library database errors on start, playback stalls, slow UX | Audirvana, Roon |
| Subscription or ~$800 lifetime | Audirvana, Roon |
| No components on Mac | foobar2000 for Mac |
| "Apple cannot check it for malicious software" (unsigned) | indie players |
| EQ needs a virtual driver; breaks with Bluetooth and OS updates | eqMac and similar |

Wishes: MusicBee / classic iTunes on Mac, fast and maintained; lossless import from Apple Music; CUE, ReplayGain, gapless, smart playlists, column browser, instant search; built-in EQ that keeps audiophile output; one-time price; Subsonic/Navidrome access; album-colour theming; visualizer; Winamp-level customization.

Not reached: Reddit (blocked, 403), MacRumors, Head-Fi, AudiophileStyle, Steve Hoffman forums (blocked), Facebook groups (need login).

## Sources

- https://news.ycombinator.com/item?id=44515266 (Petrichor launch, 106 comments)
- https://news.ycombinator.com/item?id=44697798
- https://news.ycombinator.com/item?id=44517217
- https://news.ycombinator.com/item?id=45934324
- https://news.ycombinator.com/item?id=40756910
- https://news.ycombinator.com/item?id=26345243
- https://news.ycombinator.com/item?id=45133792
- https://news.ycombinator.com/item?id=46799440
- https://news.ycombinator.com/item?id=48449743
- https://community.audirvana.com/t/error-opening-library-file-this-happens-everytime-i-start-audrivana/47342/3
- https://community.audirvana.com/t/playback-issues/47551
- https://efficient-lab.com/guides/best-hires-player-mac
- https://sounddial.eu/compare/best-mac-equalizer
- https://discussions.apple.com/thread/256138473
- https://github.com/vincentneo/LosslessSwitcher
- https://github.com/chenqi92/primuse/issues/518
- https://audifyplayer.com/guides/autoeq-headphone-profiles-windows-mac.html
