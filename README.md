# iytm 1.0.3 for macOS

This is an independent Apple Silicon test build of [iytm 1.0.2](https://github.com/sdogruyol/iytm/tree/2a2c6da156ee390a66771532578c9ff57dc71869). It requires macOS 14.4 or later. The application and the changes to Kilim are written in iyi. The app uses system frameworks directly. It includes no browser, Electron, WebView, separate player or package manager.

This branch is a standalone source preview, not an upstream release. For the existing cross-platform macOS contribution, see [upstream PR #2](https://github.com/sdogruyol/iytm/pull/2). No app archive is published in this fork; build the app locally as described below.

## Open the app

Unzip the application archive in Finder. Open iytm_Test_1.0.3.app. It can live alongside 1.0.2. This test build starts with an empty library and uses separate settings, cache and export locations. This build has an ad hoc signature. It has no Apple Developer ID or Apple notarisation. Gatekeeper may prevent launch. If you prefer to build a local copy from this source, follow the instructions below. Do not disable Gatekeeper.

Search for a song, press Return and select a result. Set English or Turkish in Settings. Choose whether the floating player appears always, only while the main window is behind another window, or never. Point at the floating player to see the controls.

## What was ported

The original home view, mixes, search, albums, artists, radio, queue, likes, playlists, public playlist import, export, history, listening statistics, timed lyrics and translations remain in the project. It retains the WebM reader, Opus decoder, volume levelling, crossfade, gapless playback, network recovery and saved playback position. The same upstream restrictions on public content and supported audio formats apply.

The audio backend now feeds stereo float PCM to Audio Queue Services and monitors the default output with Core Audio. The floating player uses a transparent NSPanel. MediaPlayer receives the title, artist, album, artwork and timeline and passes media commands to the main event loop. AppKit provides file panels and opening folders. The library uses an exclusive lock and atomic replacement. Ordinary Finder launches use the Mac application bundle identity. A second command line process pointed at the same library exits if the lock is busy.

The application was cross compiled on Linux and subsequently tested on an Apple Silicon Mac. Nine of nine offline smoke-test steps passed using a local synthetic audio fixture. In the visible playback samples, CPU averaged 7.85% of one core and median physical memory footprint was 140 MB. This was not a controlled comparison between versions. Hardware media keys, headphone changes, full-screen behaviour, a second display and the full feature matrix still need manual verification. No music service request was made during the offline test. See [TESTING.md](TESTING.md) for the test method.

## Offline performance tests

Place the extracted app beside this source directory. Run `bash macos/Measure.command verify` here for the native smoke test. Run `bash macos/Measure.command idle mini list play` for four independent measurements. See TESTING.md for the comparison with 1.0.2. The synthetic audio file is for tests only. It is excluded from the application.

## Shortcuts

| Action | Shortcut |
| --- | --- |
| Play or pause | Space or ⌘P |
| Next or previous | ⌘N or ⌘B |
| Volume | ⌘↑ or ⌘↓ |
| Mute | ⌘M |
| Like the playing song | ⌘L |
| Repeat | ⌘R |
| Search | ⌘F |
| Play selection | ⌘Return |
| Quit | ⌘Q |

Right click a track for the queue, radio, artist, album and link actions. Use Shift and the scroll wheel to move along shelves.

## Data and network

Your library is stored at `~/Library/Application Support/iytm Test 1.0.3/library.json`. Cover images go in `~/Library/Caches/iytm Test 1.0.3/covers`. Exported playlists go in `~/Music/iytm Test 1.0.3`. Use Settings to make a backup before importing an existing Windows library. Restore can add items or replace the library.

The application uses YouTube Music's undocumented InnerTube service without a Google account. Requests include search terms, song identifiers and service metadata. Upstream uses Cloudflare and Google for DNS over HTTPS before trying the system resolver. Set `IYTM_DNS=system` when launching the executable from Terminal to request system resolution only. Service changes may stop playback and use may conflict with YouTube's terms. This is an independent project with no endorsement from Google or YouTube.

## Build locally

Use Apple Silicon with macOS 14.4 or later, Apple's Command Line Tools and [iyi 0.22.0](https://github.com/iyilang/iyi/releases/tag/v0.22.0). The official arm64 archive is named `iyi-0.22.0-darwin-arm64.tar.gz`. Its SHA256 digest is `e5bf385f86ad4eddf4515f3f55c3715ba71b47c08b7428f1c236dcb991e383de`. Keep its bin, lib and share directories together. Put its bin directory on PATH or install under ~/.local.

The modified Kilim dependency is included at the original pinned revision. No dependency update is needed. From this directory run

```sh
bash macos/Build.command
```

The script builds, signs locally and verifies build/iytm_Test_1.0.3.app and creates build/iytm_Test_1.0.3.zip. The macOS build and test commands are shell scripts. The executable is compiled entirely from iyi source. See macos/PORT.txt, LICENSE and THIRD-PARTY.txt for provenance and licences.
