# Blood toolchain on this Mac

Checked on 2026-12-25, macOS 27.2.1, Apple silicon, Command Line Tools only (no Xcode), Apple clang 21.0.0.

## Answer

The toolchain works. Blood 0.0.23 installs without root, a new package tests and runs, and a `pkg/ui` program builds in about ten seconds into a 1.5 MB executable that opens a window, either directly or from a hand-made `.app` bundle. Two checks need a person and were not made: whether window glass shows the desktop through it, and whether Vietnamese input methods compose correctly in a `pkg/ui` text field.

## Install

- Command, from the Blood README: `curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh`.
- The script was read before it was run (766 lines, SHA-256 `efcfc001edd1fe2ca77705a0efbed7b780ce7efc7516ed6d64ec13699e1c6fc3`). It downloads a release archive from `anomalyco/blood`, verifies it against the release's `SHA256SUMS.txt`, and unpacks into `~/.blood`. It does not edit shell start-up files and needs no root.
- Result: `blood 0.0.23 (#d1b78d0b, store vintage #ce5d0f30)` in `~/.blood/toolchains/v0.0.23`, 227 MB. `~/.blood/bin` is not on `PATH` until added: `export PATH="$HOME/.blood/bin:$PATH"`.
- The toolchain ships its own documentation: `blood guide <topic>` and `~/.blood/default/share/skill/SKILL.md`. `blood new` writes an `AGENTS.md` into each new package.

## First package

| Command | Result | Wall time |
|---|---|---|
| `blood new hello` | package with `main.blood`, `package.blood`, `AGENTS.md` | under 1 s |
| `blood test` | 1 passed | 2.4 s |
| `blood run` | prints `hello from hello` | 0.9 s |

## A window with pkg/ui

Source: [`spikes/winprobe`](../../spikes/winprobe).

- Dependencies: `blood pkg add ui --allow-ffi --allow-callback blood_ui_live_relayout_cb`, `blood pkg add ui.app --allow-ffi`, `blood pkg lock`. Eight packages were fetched at `f3fc22cb0bea`; `ui` brings 13 C or Objective-C sources and 21 libraries.
- `blood check`: 2.7 s. `blood build winprobe.main -o ./winprobe`: 9.7 s, 1,538,933 bytes, arm64. A second entry point in the same package built in 9.2 s. `--release` on an already built entry took 1.7 s and gave the same size, so no separate figure for an optimised build was obtained.
- The executable declares `minos 15.0`, `sdk 27.2` (`vtool -show-build`), and links AppKit, Metal, QuartzCore, CoreText, CoreGraphics, ImageIO, Carbon, CoreVideo and IOSurface. Linking against the 27.2 SDK is what the system requires before giving an app the current look.
- `main.blood` uses `ui.app.run`: one dark window with a text field, a text line and a switch. It opened and drew correctly ([capture](winprobe-plain.png)).
- `glass.blood` uses `ui.app.Runner` with `Toolbar.Unified { sidebar_w: 200 }`, calls `Window.set_glass(GlassKnobs.glass(.Regular, 16))`, and gives one pane `Style { glass: .Surface }`. It opened and drew ([capture](glassprobe.png)). Observed in the capture:
  - Vietnamese text with diacritics (`từ điển`) renders correctly.
  - With the unified toolbar, content starts at the top edge of the window, so the text field sits under the window's close, minimise and zoom buttons. The app has to inset its own content.
  - `Style.glass` is a panel drawn by `pkg/ui`'s own shader, with a lit rim. It is separate from the system glass behind the whole window. In this probe it showed a darker inner shape in the lower part of the pane; the cause was not investigated.
- One compile error was met and was clear: `@derive(Clone)` on an enum is rejected with the instruction to remove it.

## App bundle

No bundling command was found in `blood build -h`, the `ui` README or its `AGENTS.md`. A bundle made by hand works: `GlassProbe.app/Contents/MacOS/glassprobe` plus an `Info.plist` with `CFBundleExecutable`, `CFBundleIdentifier`, `CFBundleName`, `CFBundlePackageType` and `LSMinimumSystemVersion`. `open GlassProbe.app` started it and the window appeared. The linker's ad-hoc signature (`codesign -dv` reports `flags=0x2(adhoc)`) was enough to run locally.

## Pinning

`toolchain: "X.Y.Z"` in `workspace.blood` or `package.blood` pins the compiler (`blood toolchain use X.Y.Z` writes it). Blood's own packages lock to the release tag of the compiler in use and are recorded in `package.lock` (from `blood guide packages`; not exercised here beyond the lock file being written).

## Not determined

- Whether window glass shows the desktop through it. A capture of one window does not include what is behind it, and the window was partly covered, so no screen capture was taken.
- Whether Telex and VNI compose correctly in a `pkg/ui` text field. This needs a person typing.
- The return value of `Window.set_glass` was not recorded.
- Build time and size of an optimised build from a clean cache.
