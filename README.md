<div align="center">

<img src="docs/banner.svg" width="100%" alt="ClipBridge: copy on one, paste on the other. Android and Mac over a USB cable, with no phone app, account or server">

[![Release](https://img.shields.io/github/v/release/Launch-Bit/clipbridge?style=flat-square&color=2563eb)](https://github.com/Launch-Bit/clipbridge/releases/latest)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-111111?style=flat-square&logo=apple)
![Android 14+](https://img.shields.io/badge/Android-14%2B-3ddc84?style=flat-square&logo=android&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-34d399?style=flat-square)](LICENSE)

[Quick start](#quick-start) · [Using ClipBridge](#using-clipbridge) · [Privacy and security](#privacy-and-security) · [Troubleshooting](#troubleshooting) · [How it works](#how-it-works)

</div>

## Why ClipBridge?

| | **ClipBridge** | Typical Wi-Fi sync apps | Typical cloud sync apps |
| --- | :---: | :---: | :---: |
| App needed on the phone | **No** | Yes | Yes |
| Account needed | **No** | Usually no | Usually yes |
| Where your clipboard travels | **USB cable** | Local network | Internet |
| Works without any network | **Yes** | No | No |
| Works without a cable | No | **Yes** | **Yes** |

Choose ClipBridge if your phone sits next to your Mac and you want your clipboard to stay off the network. If you need wireless sync, another app will suit you better.

## Features

- **Copy and paste both ways**, automatically, with no share button
- **Phone screenshots on your Mac**, ready to paste with ⌘V
- **Mac images on your phone**, saved to its gallery
- **Nothing to install on the phone**
- **Menu bar controls** to pause syncing or start at login

## See it in action

<div align="center">
<img src="docs/demo.gif" width="800" alt="Illustration: text copied on an Android phone is pasted on a Mac over USB, then copied on the Mac and pasted on the phone">

<sub>Illustration</sub>
</div>

## Quick start

**You need** a Mac with macOS 13 or later, a phone with Android 14 or later and a USB data cable.

### 1. Install on your Mac

```sh
brew install --cask launch-bit/tap/clipbridge && open -a ClipBridge
```

Answer `y` to any questions.

<details>
<summary>Install without admin rights</summary>

```sh
brew install --cask --appdir=~/Applications launch-bit/tap/clipbridge && open -a ClipBridge
```

</details>

<details>
<summary>Install without Homebrew</summary>

```sh
curl -fsSL https://github.com/Launch-Bit/clipbridge/releases/latest/download/online-install.sh | bash
```

</details>

### 2. Prepare your phone (once)

1. Open **Settings > About phone** and tap **Build number** seven times.
2. Open **Developer options** and turn on **USB debugging**.
3. Connect the cable and tap **Allow** on the phone.

### 3. Copy and paste

When the menu shows **Connected**, copy on one device and paste on the other.

> **Using an iPhone?** You don't need ClipBridge. Apple's [Universal Clipboard](https://support.apple.com/102430) is built in.

## Using ClipBridge

Click the ClipBridge icon in the menu bar.

<img src="docs/menu.png" width="300" alt="ClipBridge menu showing the connection status and four switches">

| Switch | What it does | Default |
| --- | --- | :---: |
| **Sync clipboard** | Copies text both ways. Turning it off pauses everything | On |
| **Screenshots to Mac** | Puts each new phone screenshot on the Mac clipboard | Off |
| **Images to phone** | Saves images you copy on the Mac to the phone's gallery | Off |
| **Start at login** | Opens ClipBridge when your Mac starts | Off |

**Phone screenshot to Mac:** take the screenshot, wait a moment, then press **⌘V**. It replaces what was on your Mac clipboard.

**Mac screenshot to phone:** press **⌘⌃⇧4** and select an area. It appears in your phone's gallery, in the **ClipBridge** folder.

## Privacy and security

- **Your data stays on the cable.** ClipBridge has no networking code and talks only to a USB device.
- **Marked secrets are skipped.** Text that apps flag as sensitive or concealed is not synced.

> [!IMPORTANT]
> - **Unmarked secrets are synced**, including passwords that an app does not flag. Turn off **Sync clipboard** when handling them.
> - **With Screenshots to Mac on, every new screenshot is sent.**
> - **USB debugging gives your Mac broad control of your phone.** Only allow computers you trust.
> - **The app is not notarized by Apple.** The installers remove the macOS download flag so it can open. Company-managed devices may block it.

## Update and uninstall

**Update**

```sh
brew update && brew upgrade clipbridge && open -a ClipBridge
```

**Uninstall:** turn off **Start at login**, quit ClipBridge, then run:

```sh
brew uninstall clipbridge
```

Installed without Homebrew? Run the install command again to update, or delete `~/Applications/ClipBridge.app` to uninstall.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| **Waiting for phone** | Check the cable and USB debugging, and tap **Allow**. Connect only one phone |
| **Connected**, but nothing syncs | Unlock the phone. Android blocks the clipboard while locked |
| Screenshots don't arrive | Turn on **Screenshots to Mac**. Only new files in `Pictures/Screenshots` or `DCIM/Screenshots` are sent |
| **adb not found** | Run `brew install android-platform-tools` |
| **helper error** | [Open an issue](https://github.com/Launch-Bit/clipbridge/issues) with that line, your phone model and Android version |

**Tested with** a Pixel 6a and a Samsung Galaxy S25, both on Android 17. Screenshot and image sync are tested on the Pixel 6a only. Other phones and Intel Macs are untested.

## How it works

A Swift menu bar app copies a small Java helper to the phone and runs it through ADB.

<div align="center">
<img src="docs/how-it-works.svg" width="800" alt="The Mac app and a small helper on the phone exchange text both ways, screenshots from phone to Mac and copied images from Mac to phone, over a USB cable using ADB">
</div>

<details>
<summary>Design details</summary>

- **Why ADB?** Android only lets the app in focus or the default keyboard read the clipboard. The helper runs as the ADB shell user, which can read it in the background.
- **Protocol.** One line per item over `adb shell`: `C <base64 text>` or `I <base64 image>`. The Mac sends `S 1` or `S 0` to start or stop watching for screenshots. Base64 is an encoding, not encryption.
- **No loops.** Each side remembers the last text it synced and does not send it back.
- **Limits.** Text up to 100 KB and images up to 10 MB. What was copied before connecting is not sent.
- **Reconnecting.** The Mac app retries every 3 seconds.
- **Compatibility.** The helper uses internal Android classes, so a phone maker or a new Android version can break it.

</details>

## Contributing

Pull requests are welcome. Changes reach `main` only through a reviewed pull request.

1. Fork the repo and create a branch.
2. Run `./build.sh`. It needs Xcode, Java and the Android SDK (platform 36, build tools 36.0.0).
3. Test copy and paste in both directions on a real phone.
4. Open a pull request and say which Mac, phone and Android version you tested.

Leave version numbers unchanged, because merging app changes publishes a release automatically. Label the pull request `minor` or `major` for a bigger version step, or `skip-notes` to leave it out of the release notes.

## License

[MIT](LICENSE)
