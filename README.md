# LyricFlow

LyricFlow is an iOS music player that streams from YouTube Music and shows
lyrics in time with the singing, highlighted syllable by syllable. The
interface follows the layout of Apple's Music app: four tabs, a floating
mini player, and a full-screen player where the lyrics take over the screen.

**English** · [日本語](README.ja.md)

![License: MIT](https://img.shields.io/badge/license-MIT-blue)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-lightgrey)
![SwiftUI](https://img.shields.io/badge/SwiftUI-orange)

> LyricFlow is an unofficial, independent project. It is not affiliated
> with YouTube, Google, or Apple.

## Features

### Home

The explore feed from YouTube Music: recommended songs, albums and
playlists. Tapping a song starts playback; albums and playlists open their
own pages. The account button in the corner opens Settings.

<img src="docs/screenshots/home.png" width="320">

### New Releases

Recently released albums and singles, fetched from YouTube Music. Each
entry opens the corresponding album page.

<img src="docs/screenshots/new-releases.png" width="320">

### Library

Everything kept on the device: favourite songs, recently played tracks,
saved albums and singles, and playlists you create yourself. There is also
a monthly and yearly Replay that totals your listening time and ranks your
most-played songs, artists and albums.

<img src="docs/screenshots/library.png" width="320">

### Search

One search box covering songs, albums and artists, with the closest match
shown first. Below it are genre categories — J-Pop, Anime, K-Pop, Charts
and others — each opening a page of top songs and official playlists.
Recent searches are kept, and a second segment searches your own library
instead.

| Categories | Results |
| --- | --- |
| <img src="docs/screenshots/search.png" width="300"> | <img src="docs/screenshots/search-results.png" width="300"> |

### Artist pages

Opening an artist shows their photo and logo, top songs, albums and
singles, and a biography when Apple Music has one. The page background
takes its colour from the artwork, and the play and favourite buttons
follow the logo colour.

<img src="docs/screenshots/artist.png" width="320">

### Player

A queue with shuffle and repeat, an up-next list, and a history panel you
pull down from the top. Automix keeps the music going with similar tracks
when the queue runs out, and crossfade blends track changes. Loudness is
evened out between songs using YouTube's loudness data. When a track would
play the audio of its music video, LyricFlow substitutes the album version
instead, so the synced lyrics stay in time. From the player you can jump
to the artist or album page, add the song to a playlist, or share it.
Playback continues in the background with lock screen controls.

### Lyrics

The highlight sweeps through each line as it is sung, following
word-level timing where the source provides it. Lyrics come from QQ
Music, LyricsPlus, LRCLIB or YouTube Music, tried in that order; the
provider and a timing offset can be set per song. Long instrumental gaps
show three pulsing dots, lines above and below the current one recede
with blur, and the composer's name appears after the last line when it
can be found. Tapping a line seeks to it.

<img src="docs/screenshots/lyrics.png" width="320">

### Settings

Accent colour, light/dark appearance, lyrics text size and weight,
provider choice, Sound Check and crossfade options, and the icon shown
for AirPods. YouTube sign-in is optional and lives here, along with cache
and history clearing, data export/import for moving to a fresh install,
and an error log for diagnostics.

## Install

There is no App Store release. Download the unsigned IPA from
[GitHub Releases](https://github.com/nununununununununununununu/LyricFlow/releases/latest)
(no GitHub account needed):

**[Download LyricFlow.ipa](https://github.com/nununununununununununununu/LyricFlow/releases/latest/download/LyricFlow.ipa)**

Then sign and install it with a sideloading tool (iloader, SideStore,
AltStore, …) using your own Apple ID.

### SideStore / AltStore source

Add this source in SideStore or AltStore to install and update LyricFlow
from inside the app:

```
https://raw.githubusercontent.com/nununununununununununununu/LyricFlow/main/altstore.json
```

Requires an iPhone on iOS 17.0 or later.

Development builds between releases are produced by GitHub Actions as
the **LyricFlow-unsigned** artifact on the
[Actions](https://github.com/nununununununununununununu/LyricFlow/actions) tab
(downloading artifacts requires a GitHub login).

## Building

Open `LyricFlow.xcodeproj` in Xcode and build, or push to `main` and let
the GitHub Actions workflow produce the unsigned IPA. The version number
is `MARKETING_VERSION` in `project.pbxproj`. Release notes are in
[CHANGELOG.md](CHANGELOG.md). Versions are three-part from v17.11.2
(v17.111 reads as 17.11.1, v17.108 as 17.10.8): bug fixes and small
improvements step the third part, and every ten of those step the
second (17.11.9 -> 17.12.0).

## Known limitations

- Streams that only exist as signature-ciphered URLs cannot be played.
- Duet and backing-vocal lyric lines are not rendered specially.
- Home and New Releases depend on YouTube Music's response formats and
  may break when those change.
- No offline downloads.

## Disclaimer

LyricFlow does not host or store any music; it streams from public or
user-authenticated APIs. It is made for personal and educational use, and
you are responsible for using it within your local copyright law and the
YouTube Terms of Service.

## License

MIT — see [LICENSE](LICENSE).
