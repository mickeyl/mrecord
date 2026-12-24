# Bildfang

Minimal macOS screen recorder: a menu-bar app plus the `mrecord` client. SwiftPM
only, no Xcode project. macOS 15+, Apple silicon.

## Scope

Area, display or several windows, always with system audio, then trim and
export. No microphone, cloud, accounts, zoom effects or multi-track timeline.
The editor trims a single movie. For exports there is a maximum file size, but
deliberately no choice of formats or quality levels. Push back on
features that turn this into the kind of recorder it was written to replace.

## Architecture

- `Sources/Core` — capture and encoding, no UI. `Recorder` runs one `SCStream`
  per source, `Compositor` draws them onto the `StageLayout`, `MovieWriter`
  encodes with `AVAssetWriter`.
- `Sources/Bildfang` — AppKit menu-bar app with a SwiftUI window picker.
  `App` owns the state machine that menu, shortcut and client share.
- `Sources/mrecord` — client. Talks to the app through a local `CFMessagePort`
  (`Control.swift`) and ships in `Contents/Helpers` of the app.

## Learned the hard way

- **Capture in exact native pixels.** An output size that differs by one pixel
  makes ScreenCaptureKit resample the whole picture and blurs text. HEVC needs
  even dimensions, so crop. `StageLayoutTests` guards this.
- `SCStreamConfiguration.backgroundColor` is not retained. A temporary color
  crashes when `SCStream` copies the configuration.
- Still content delivers no frames. The writer then holds back audio, so
  `Recorder` repeats the last picture every half second.
- Each window stream would deliver the sound of its whole app. Several windows
  share one audio stream instead. It starts first, otherwise sound is missing
  at the beginning.
- The screen recording permission belongs to the code signature. Sign with
  Developer ID and test the copy in `/Applications` that was opened through
  Launch Services. A binary started from a shell uses the terminal's permission
  and proves nothing.
- `SCContentSharingPicker` does not offer every display when several are
  connected. `Overlays` lets the user click a display instead.
- `NSApp.activate()` is only a request. After stopping from the menu bar macOS
  may refuse it, so the editor also needs `orderFrontRegardless()`.
- Views without an intrinsic size, like a player, may collapse in `NSStackView`.
- An editor without focus swallows the first click, see `DirectHostingView`.
- `AVPlayer` stops at once when it is started at `forwardPlaybackEndTime`, even
  if a seek back is under way. `Playback` starts only after the seek.
- The status item is mirrored to every display, so the pulse redraws the image
  instead of animating a layer.

## Conventions

- Localize through `Strings.swift` and both `Localizable.strings` files.
- Never put screenshots of real windows into the repository, use demo content.
- Keep README, `mrecord --help` and CHANGELOG in sync with behavior.

## Releasing

1. Set the version in `Resources/Info.plist` and `Sources/Core/Core.swift` (a
   test compares them) and date the changelog entry. Commit.
2. `make release NOTARY_PROFILE=NOTARIZE`
3. Upload `build/Bildfang-<version>-macOS.zip` to a GitHub release tagged
   `v<version>`.
4. Put version and checksum into `Casks/bildfang.rb` in `../homebrew-formulae`.
