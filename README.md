<div align="center">

<img src="Cirrus/Assets.xcassets/AppIcon.appiconset/icon_128x128.png" alt="Cirrus logo" width="96">

# Cirrus

**Run your rclone syncs from the Mac menu bar, no shell scripts needed.**

[![Release](https://img.shields.io/github/v/release/Sleepy-Magpie-LLC/Cirrus?style=flat-square)](https://github.com/Sleepy-Magpie-LLC/Cirrus/releases)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey?style=flat-square)
![Built with](https://img.shields.io/badge/built%20with-Swift-orange?style=flat-square)
![License](https://img.shields.io/badge/license-FCL--1.0--ALv2-blue?style=flat-square)

<img src="docs/images/hero.png" alt="Cirrus menu bar popup" width="380">

</div>

## What it does

Cirrus is a menu bar app for [rclone](https://rclone.org/). You save each sync as a profile, then start it with two clicks or run it on a schedule. It shows live output and keeps a history of every run.

## Why use it

- 🖥️ **Native menu bar app.** See every profile and its last status at a glance.
- 📋 **Paste to create.** Paste an rclone command and the form fills itself in.
- ⏰ **Built-in scheduling.** Pick a time with the cron builder and jobs run while the app is open.
- 📊 **Live logs and history.** Watch a run as it happens, then look back at past runs.
- 🔔 **Safe by default.** Jobs will not start when you are offline.

## Install

Download `Cirrus-<version>.zip` from the [releases page](https://github.com/Sleepy-Magpie-LLC/Cirrus/releases), unzip it, and drag `Cirrus.app` to `/Applications`.

<details>
<summary>Other install options</summary>

Needs macOS 14 (Sonoma) or later. Cirrus finds rclone in your PATH, or you can point it at a binary in Settings. It can also install rclone to `~/.local/bin` for you.

To build from source (needs Xcode 16.3+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen)):

```bash
git clone https://github.com/Sleepy-Magpie-LLC/Cirrus.git
cd Cirrus
brew install xcodegen
xcodegen generate
./build-release.sh
```

</details>

## Quick start

1. Launch Cirrus and look for the cloud icon in your menu bar (it has no Dock icon).
2. Open the main window, go to **Profiles**, and add a profile. Or paste an rclone command to create one.
3. Click the menu bar icon and start your profile.

More: [User guide](docs/GUIDE.md)

## Development

```bash
xcodegen generate
xcodebuild -project Cirrus.xcodeproj -scheme Cirrus -configuration Debug build
xcodebuild test -project Cirrus.xcodeproj -scheme CirrusTests -destination 'platform=macOS'
```

See [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) for setup, architecture, and releases.

---

<div align="center">
<sub>FCL-1.0-ALv2 License · Made by <a href="https://github.com/Sleepy-Magpie-LLC">Sleepy Magpie</a></sub>
</div>
