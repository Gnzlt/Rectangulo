<div align="center">

<img src="logo.png" width="160" alt="">

<h1>Rectangulo</h1>

**Five keyboard shortcuts to arrange your Mac's windows. Nothing else.**

[![Release](https://img.shields.io/github/v/release/Gnzlt/Rectangulo?label=release&color=blue)](https://github.com/Gnzlt/Rectangulo/releases/latest)
[![Build](https://github.com/Gnzlt/Rectangulo/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/Gnzlt/Rectangulo/actions/workflows/build.yml)
![macOS 15 or later](https://img.shields.io/badge/macOS-15%2B-black?logo=apple)
![Apple silicon](https://img.shields.io/badge/Apple-silicon-black?logo=apple)
[![MIT license](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[**Download**](https://github.com/Gnzlt/Rectangulo/releases/latest) · [Install](#install) · [Usage](#usage) · [How it works](#how-it-works) · [Troubleshooting](#troubleshooting)

<img src="shortcuts.png" width="600" alt="Option and Command with left arrow for left half, right arrow for right half, Return to fill the screen, D to center, and C for center two-thirds">

</div>

## Why Rectangulo

- **Native animations.** It uses macOS's own window tiling where it can, so windows move the way the system moves them.
- **Out of the way.** No menu bar icon, no Dock icon and nothing to set up beyond one permission. It uses about 6 MB of memory while it waits.
- **Private.** It never sees what you type and collects nothing. It goes online only to check for a new version when you open its About window.
- **Small.** A few Swift files with no dependencies.

## Install

You need a Mac with Apple silicon and macOS 15 or later.

1. Download `Rectangulo.dmg` from the [latest release](https://github.com/Gnzlt/Rectangulo/releases/latest), open it and drag Rectangulo onto the Applications folder.
2. Open Rectangulo from Applications. macOS blocks it the first time, because the app isn't notarized by Apple. Go to **System Settings > Privacy & Security** and click **Open Anyway**.
3. Turn on **Rectangulo** in **System Settings > Privacy & Security > Accessibility**. macOS requires this for any app that moves windows.

The shortcuts then appear on screen for 10 seconds, and you're ready to go.

To start Rectangulo when you log in, open it again while it's running and tick **Start at login**.

<details>
<summary><b>Build it yourself</b></summary>

<br>

You need Apple's command line tools (`xcode-select --install`).

```bash
git clone https://github.com/Gnzlt/Rectangulo.git
cd Rectangulo
make install
```

This installs the app in `~/Applications`, sets it to start at login and opens it. Then turn it on under Accessibility, as in step 3.

| Command | What it does |
| --- | --- |
| `make test` | Runs the tests |
| `make status` | Shows whether the app is running and starts at login |
| `make icon` | Rebuilds the icon after you edit it in Icon Composer (needs Xcode) |
| `make dist` | Builds the disk image used for releases |
| `make uninstall` | Removes the app, its login item, its settings and its permission |

If you have an Apple Development certificate, `make install` signs with it, so the permission survives rebuilds. Without one, macOS asks again after each rebuild.

**Sharing a build?** Use `make dist`. Apps from `make build` or `make install` can contain your certificate's email address.

</details>

<details>
<summary><b>Update or uninstall</b></summary>

<br>

**Update:** quit the app with `pkill -x Rectangulo`, replace it with the new version and open it. macOS asks you to click **Open Anyway** again, but keeps the Accessibility permission.

**Uninstall:** open Rectangulo while it's running and untick **Start at login**. Then quit it with `pkill -x Rectangulo` and move the app to the Trash.

</details>

## Usage

Press a shortcut and the front window moves.

Open Rectangulo again while it's running to:

- see the shortcuts
- allow the Accessibility permission, if it's missing
- turn **Start at login** on or off
- check which version you have
- download an update, if there is one

## How it works

- **Shortcuts** are registered with `RegisterEventHotKey`, so macOS tells the app only about those five combinations.
- **Halves, fill and center** trigger the matching command in the front app's Window menu. Rectangulo finds it by its internal ID, such as `_zoomLeft:`, so it works in any language. Those IDs are private to Apple: if an update changes them, windows still move, but without the native animation.
- **Center two-thirds** doesn't exist in macOS, so Rectangulo animates it. It skips the animation if Reduce Motion is on or the other app is too slow to keep up.
- **Windows that can't take the requested size** are aligned as closely as possible and kept inside the screen.

## Troubleshooting

| What happens | Why | What to do |
| --- | --- | --- |
| You hear a beep and nothing moves | Rectangulo doesn't have the Accessibility permission | Open Rectangulo again, click **Allow in System Settings** and turn it on |
| You hear a beep, but the permission is on | There's no window it can move | Leave full screen, or close any dialog attached to the window |
| macOS does something else | macOS uses the same shortcut | Change it in **System Settings > Keyboard > Keyboard Shortcuts > Windows** |
| Another app's shortcut stopped working | Rectangulo takes priority over other apps | Use that app's menu instead. In Chrome, this affects switching tabs with <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>←</kbd> / <kbd>→</kbd> and opening Inspect with <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>C</kbd> |

## Credits

Inspired by [Rectangle](https://github.com/rxhanson/Rectangle) by Ryan Hanson, which I used and loved for years. Rectangulo is an independent app, written from scratch with only the five shortcuts I use. Some of its window handling follows ideas from Rectangle, but no code was copied. If you want a full window manager, get Rectangle.

## License

[MIT](LICENSE) © [Gonzalo Toledano](https://gnzlt.com)
