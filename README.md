<p align="center">
  <img src="docs/images/icon.png" alt="Bildfang icon: two viewfinder corners around a red recording dot" width="128">
</p>

# Bildfang

A screen recorder for macOS that does three things: record **an area**, **a
display**, or **several windows side by side** — always with system audio. Then
trim, export, done. It lives in the menu bar and comes with a command-line
client called `mrecord`.

There's no account, no cloud, no multi-track timeline and no zoom effect. The microphone
stays off.

<p align="center">
  <img src="docs/images/stage.png" alt="Bildfang's editor after recording three windows: a code editor, an oscilloscope and a serial monitor, arranged side by side on a dark stage" width="920">
</p>

*Bildfang* is German for “picture catch”.

## Recording

Press **⌃⌥⌘R** or click the viewfinder corners in the menu bar, then press one key:

| Key | Records |
|---|---|
| **A** | An area. Drag and release. Esc cancels. |
| **B** | A display. Click the one you want. Esc cancels. |
| **C** | One or more windows. Click them in the order you want them, then press Return. |

While recording, the menu-bar icon turns into a slowly pulsing red square.
Click it, or press **⌃⌥⌘R** again, to stop. A small editor opens where you can
trim and export. The original always stays in `~/Movies/Bildfang`.

### The stage

<p align="center">
  <img src="docs/images/window-picker.png" alt="Bildfang's window picker with three selected windows, numbered in the order they will appear" width="640">
</p>

Several windows are recorded individually and put next to each other in the
movie. Nothing moves on your desktop. The windows may overlap or sit on
different displays.

- The order in which you click is the order from left to right.
- Windows keep their native pixels. A row that gets too wide for the encoder
  wraps before anything is scaled down.
- A window that shrinks while recording is centered in its slot. One that is
  closed may stay visible as its last picture.
- The picker offers windows on the desktops that are currently visible.

### Trimming and exporting

Drag the yellow handles, or move the playhead and press a key. Playback stays
within the part you keep.

| Key | Does |
|---|---|
| **Space** | Play or pause |
| **I** / **O** | Start or end here |
| **←** / **→** | One frame back or forward |
| **Return** | Export |

Without a cut, the export is an exact copy of the recording. If the file has to
fit into a mail, enter a maximum size in the save dialog. Bildfang then reduces
the quality, and if necessary the picture size, until it does.

### Picture and sound

- MP4 with HEVC at constant quality, up to 30 frames per second and about 20
  megapixels, plus AAC stereo.
- Sources are captured in native pixels. Resampling a window by a single pixel
  is enough to blur its text, so Bildfang crops instead.
- With windows, you hear the apps they belong to. macOS delivers sound per app,
  so other windows of the same app are audible, too. This does not change when
  a recorded window is closed.
- macOS replaces the window buttons with its own sharing indicator while a
  window is being recorded.

## Command line

```sh
mrecord area
mrecord windows
mrecord screen                 # asks which display
mrecord displays               # list displays with their IDs, --json for scripts
mrecord screen --display 9     # record a display without asking
mrecord status
mrecord stop
```

`mrecord` controls the menu-bar app and starts it if necessary. Commands return
as soon as they are accepted; `mrecord status` prints `recording` once the first
picture has been written. The other states are `idle`, `area`, `screen`,
`windows`, `starting` and `stopping`. `mrecord stop` while `starting` cancels.

Exit codes: `0` accepted, `1` app unavailable, `2` not possible in the current
state, `64` usage error.

## Installing

Bildfang needs macOS 15 or later on Apple silicon.

### Homebrew

```sh
brew trust --cask mickeyl/formulae/bildfang
brew install --cask mickeyl/formulae/bildfang
```

This installs the app and puts `mrecord` into your path.

### From source

With Xcode 26 or later:

```sh
make run
```

This builds Bildfang, installs it to `/Applications`, links `mrecord` into
`~/.local/bin` and starts the app. `make` lists all targets.

### Permission

macOS asks for *Screen & System Audio Recording* the first time you record.
Grant it, then let macOS restart the app.

The permission is tied to the code signature. If you build from source without a
certificate, every build looks like a new app. Should macOS keep asking although
the switch is on, run `make reset-permission` and grant it once more.

### Uninstalling

Turn off **Open at login** in the menu if you enabled it, then run
`brew uninstall --cask bildfang` or `make uninstall`. Your recordings stay.

## Why another screen recorder?

macOS 27 records system audio on its own, so if you need one window or one
display, <kbd>⇧⌘5</kbd> may be all you want. Bildfang exists for the stage, for
the command line, and for going from a shortcut to a trimmed movie without
an application in between.

## License

MIT — see [LICENSE](LICENSE).
