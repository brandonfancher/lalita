# Lalitā for iOS

A native SwiftUI app for browsing the shlokas, choosing a practice range, and chanting along with the Ranjani–Gayatri recording. It is a personal proof of concept, separate from the website. The website's Jam page has no counterpart here.

## Opening it

Open `Lalita.xcodeproj` in Xcode 16 or later, choose a signing team for the `Lalita` target, and run it on an iOS 17+ device or simulator.

The project is generated from `project.yml` by [XcodeGen](https://github.com/yonaskolb/XcodeGen). After adding files or changing settings, run `xcodegen` in this folder rather than editing the project by hand.

## Layout

- `LalitaCore/` is a Swift package with no UIKit or AVFoundation in it. It holds the data models, the shloka library, practice ranges, the audio protocol, and the practice engine. Its tests run in Xcode or with `swift test` here on macOS or Linux. They read the repo's real `data/`.
- `Lalita/` is the app target:
  - `App/` holds the app entry point and the model that wires everything together.
  - `Audio/` holds the audio backends, the audio session, and Now Playing.
  - `Views/` holds the screens.
  - `Artwork/` holds the extension point for shloka artwork.
- The app bundles the website's `../data/index.json` and `../data/modules/` directly. Nothing is copied, so the app always ships the data the site was built from.

## Audio

`PracticeSession` (in `LalitaCore`) drives any `AudioPlayback` backend. A backend only plays, pauses, seeks, sets its rate, and reports its clock. The session owns everything else:

- the shloka timings,
- the 0.2 s start preroll and the 0.15 s × rate stop lead,
- looping the range or one shloka,
- following which shloka is sounding,
- stopping at the end of the range,
- the Now Playing snapshot.

Each backend declares `AudioCapabilities`, and the rest of the app reads these instead of checking concrete types:

| Backend | Background playback | Lock screen controls | Speed |
| --- | --- | --- | --- |
| `YouTubePlayback` (default) | no | no | yes |
| `LocalFilePlayback` | yes | yes | yes |

The YouTube embed plays in the foreground only, in a visible player. The session pauses it when the app goes to the background or the chant screen closes. No background or audio-only YouTube playback is attempted.

`AudioSessionController` (the `.playback` category, interruptions, route changes) and `NowPlayingController` (`MPNowPlayingInfoCenter` and `MPRemoteCommandCenter`) are always wired to the session. Now Playing and the remote commands turn on only when the backend has `.systemMediaControls`. `Info.plist` already declares the `audio` background mode.

### Swapping in local audio

Add a file named `chant.m4a` (or `.mp3`, `.aac`, `.wav`, `.caf`) under `Lalita/` and run `xcodegen`. `ChantAudioSource` then plays it with `LocalFilePlayback`, and background audio and lock screen controls work with no other changes. The file must be the same full-length performance the module timings were measured against. Copies of the recording are ignored by git and must not be committed.

A source on a different timeline, such as one file per shloka, needs two things:

- its own `ChantTimeline`, mapping each shloka to a segment,
- a backend that plays those segments one after another as a single timeline.

The session and the screens stay as they are.

## Artwork

The website's artwork is drawn by React components, so none ships with the app yet. `artDataUri()` in `src/lib/og/art.tsx` renders any of them to a standalone SVG. Export those to PDF or PNG and add them to the asset catalog as `art-000` … `art-182`. `BundledArtworkProvider` then shows them on shloka pages, on the chant cards, and as Now Playing artwork.
