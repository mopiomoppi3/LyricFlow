<div align="center">

# LyricFlow

### A native YouTube Music client for iOS, with word-synced lyrics

**English** · [日本語](README.ja.md)

[![License](https://img.shields.io/badge/license-MIT-blue?style=for-the-badge&labelColor=0d1117)](LICENSE)
[![Platform](https://img.shields.io/badge/iOS-17%2B-lightgrey?style=for-the-badge&labelColor=0d1117)](#download)
[![Swift](https://img.shields.io/badge/Swift-SwiftUI-orange?style=for-the-badge&labelColor=0d1117)](#build-from-source)

[**Download**](#download) · [**Features**](#features) · [**Screenshots**](#screenshots) · [**Build**](#build-from-source) · [**Disclaimer**](#disclaimer) · [**License**](#license)

</div>

> [!IMPORTANT]
> LyricFlow is not affiliated with, endorsed by, or connected to YouTube, Google, or Apple in any way. Use it at your own discretion.

---

<div align="center">

<h1><a id="screenshots"></a>Screenshots</h1>

| Home | New Releases | Library | Search |
| --- | --- | --- | --- |
| <img src="docs/screenshots/home.png" width="200"> | <img src="docs/screenshots/new-releases.png" width="200"> | <img src="docs/screenshots/library.png" width="200"> | <img src="docs/screenshots/search.png" width="200"> |

| Search Results | Artist | Lyrics |
| --- | --- | --- |
| <img src="docs/screenshots/search-results.png" width="200"> | <img src="docs/screenshots/artist.png" width="200"> | <img src="docs/screenshots/lyrics.png" width="200"> |

</div>

---

<div align="center">

<h1><a id="features"></a>Features</h1>

<table>
  <tr>
    <td width="50%" valign="top">

#### Home
- **Explore feed** from YouTube Music — recommended songs, albums and playlists.
- Tap any song to start playback; tap an album or playlist to open its page.
- Account button opens Settings.

#### New Releases
- **Latest albums and singles**, updated from YouTube Music.
- Tap a release to open its album page and play it.

#### Library
- **Favourites, recently played, and saved albums**, stored on-device.
- **Your own playlists** — create, sort, add and remove tracks, plus a built-in favourites playlist.
- Grid of saved albums and singles.
- **Monthly and yearly Replay** — total listening time and your top songs, artists and albums, from an on-device listening log.

#### Search
- **Songs, albums and artists** in one search, with the best match first.
- **Genre categories** (J-Pop, Anime, K-Pop, Charts and more) leading to genre pages with top songs and official playlists.
- Recent searches, and a Library segment that searches your favourites and history.

    </td>
    <td width="50%" valign="top">

#### Player
- **Queue, shuffle, repeat** (all / one), up-next and history panels.
- **Automix** appends similar tracks automatically; **crossfade** with adjustable length.
- **Sound Check** loudness normalization based on each track's loudness data.
- **Album-audio substitution** — when a track would play music-video audio, a verified album version is used instead so synced lyrics stay in time.
- Jump to the artist or album page, add to a playlist, share the track.
- Background playback with lock screen and Control Center controls.

#### Lyrics
- **Word/syllable-synced karaoke highlighting** that sweeps through each line as it is sung.
- **Multiple providers** — QQ Music, LyricsPlus, LRCLIB and YouTube Music, tried in order with fallbacks.
- **Per-track settings** — choose the lyrics provider and timing offset for each song.
- **Interlude dots** during long instrumental gaps, cascade scrolling, and blur/opacity depth for surrounding lines.
- **Composer credits** shown at the end of the lyrics when available.
- Tap a line to seek to it; manual scrolling pauses auto-follow.

#### Settings
- **Accent color** and appearance (system / light / dark).
- **Lyrics font size and weight**, provider selection and label toggle, timing offset, interlude dots toggle.
- Playback options: Sound Check, crossfade length, AirPods icon and device name.
- **Optional YouTube sign-in**, cache/history clearing, and an error log viewer.

    </td>
  </tr>
</table>

</div>

---

<div align="center">

<h1><a id="download"></a>Download</h1>

</div>

LyricFlow is distributed as an **unsigned IPA** built by GitHub Actions. There is no App Store release.

1. Open the [Actions](https://github.com/mopiomoppi3/LyricFlow/actions) tab and pick the latest successful **Build unsigned IPA** run.
2. Download the **LyricFlow-unsigned** artifact and unzip it to get the IPA.
3. Sign and install it with a sideloading tool such as iloader, SideStore, or AltStore using your own Apple ID.

Requirements: **iPhone running iOS 17.0 or later**.

---

<div align="center">

<h1><a id="build-from-source"></a>Build from Source</h1>

</div>

Clone the repository and open `LyricFlow.xcodeproj` in Xcode, or push to the `main` branch to let GitHub Actions build an unsigned IPA (the workflow can also be run manually). The app version is managed by `MARKETING_VERSION` in `project.pbxproj`.

See [CHANGELOG.md](CHANGELOG.md) for the release history.

### Known limitations

- Only streams with direct URLs are supported; tracks available only as signature-ciphered URLs cannot be played.
- Duet / backing-vocal lyric lines are not supported.
- Home and New Releases depend on YouTube Music response formats and may break if those change.
- Offline downloads are not supported.

---

<div align="center">

<h1><a id="disclaimer"></a>Disclaimer</h1>

</div>

LyricFlow is an independent, unofficial third-party music player. It is **not** associated with Google LLC, YouTube Music, or Apple Inc. It does not host or store any music files; it streams media directly from public or user-authenticated APIs. This software is created for personal and educational use, and users are responsible for ensuring their usage complies with local copyright laws and the YouTube Terms of Service.

---

<div align="center">

<h1><a id="license"></a>License</h1>

This project is licensed under the **MIT License**. See the [LICENSE](LICENSE) file for details.

</div>
