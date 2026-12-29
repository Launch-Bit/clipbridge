<div align="center">

<img src="docs/icon.svg" width="128" height="128" alt="ClipBridge icon">

# ClipBridge

**Copy on your Android phone. Paste on your Mac. And the reverse.**

Universal clipboard over a USB cable, with no app on the phone, no account and no server.

[![Release](https://img.shields.io/github/v/release/Launch-Bit/clipbridge?style=flat-square&color=2563eb)](https://github.com/Launch-Bit/clipbridge/releases/latest)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-111111?style=flat-square&logo=apple)
![Android 14+](https://img.shields.io/badge/Android-14%2B-3ddc84?style=flat-square&logo=android&logoColor=white)
[![Homebrew](https://img.shields.io/badge/Homebrew-tap-fbb040?style=flat-square&logo=homebrew&logoColor=white)](https://github.com/Launch-Bit/homebrew-tap)
[![License: MIT](https://img.shields.io/badge/License-MIT-34d399?style=flat-square)](LICENSE)

[Install](#-install) · [Features](#-features) · [Using it](#-using-clipbridge) · [How it works](#-how-it-works) · [Troubleshooting](#-troubleshooting) · [Contributing](#-contributing)

<img src="docs/demo.gif" width="800" alt="Illustration: text copied on an Android phone is pasted on a Mac over USB, then copied on the Mac and pasted on the phone">

<sub>Illustration</sub>

</div>

---

## 🚀 Install

```sh
brew install --cask launch-bit/tap/clipbridge && open -a ClipBridge
```

<details>
<summary><b>No admin rights?</b></summary>

```sh
brew install --cask --appdir=~/Applications launch-bit/tap/clipbridge && open -a ClipBridge
```

</details>

<details>
<summary><b>No Homebrew?</b></summary>

```sh
curl -fsSL https://github.com/Launch-Bit/clipbridge/releases/latest/download/online-install.sh | bash
```

</details>

Answer `y` to any questions, then set up your phone once:

1. **Settings > About phone:** tap **Build number** 7 times.
2. **Developer options:** turn on **USB debugging**.
3. **Connect the cable** and tap **Allow** on the phone.

When the menu bar icon says **Connected**, you're ready.

## ✨ Features

| | |
| --- | --- |
| 🔁 **Two-way sync** | Copy on either device, paste on the other |
| ⚡ **Automatic** | No share button and no app switching |
| 🔌 **USB only** | Your text travels over the cable |
| 📸 **Screenshots to your Mac** | Take one on the phone, press ⌘ V on the Mac (off by default) |
| 🖼️ **Mac images to your phone** | Copied images are saved in the phone's gallery (off by default) |
| 📱 **Nothing to install on the phone** | A small helper runs through ADB |
| 🔒 **Skips marked secrets** | Sensitive and concealed items are left alone |
| ⏸️ **Pause any time** | From the menu bar |
| 🖥️ **Starts with your Mac** | Optional **Start at login** |

## 🎛 Using ClipBridge

Click the icon in the menu bar.

<img src="docs/menu.png" width="300" alt="ClipBridge menu showing the connection status and four switches">

| Switch | What it does | Default |
| --- | --- | --- |
| **Sync clipboard** | Copies text both ways. Turning it off pauses everything | On |
| **Screenshots to Mac** | Puts each new phone screenshot on the Mac clipboard | Off |
| **Images to phone** | Saves images you copy on the Mac to the phone's gallery | Off |
| **Start at login** | Opens ClipBridge when your Mac starts | Off |

**Phone screenshot to Mac:** take the screenshot, wait a moment, then press **⌘ V**. It replaces whatever was on the Mac clipboard.

**Mac screenshot to phone:** press **⌘ ⌃ ⇧ 4** and select an area. Find it in your phone's gallery, in the **ClipBridge** folder.

## 📋 Requirements

- A Mac with macOS 13 or later
- An Android phone with Android 14 or later
- A USB data cable

**Using an iPhone?** You don't need ClipBridge. Apple's [Universal Clipboard](https://support.apple.com/102430) is built in.

**Tested with** a Pixel 6a and a Samsung Galaxy S25, both on Android 17. Screenshot and image sync are tested on the Pixel 6a only. Other phones and Intel Macs are untested.

> [!IMPORTANT]
> - **Everything you copy is synced**, including passwords that an app does not mark as sensitive. With **Screenshots to Mac** on, every screenshot is sent too.
> - **USB debugging gives your Mac broad control of your phone.** Only allow computers you trust.
> - **The app is not notarized by Apple.** The installers remove the macOS download flag so it can open. Company-managed devices may block it.

## 🔄 Update and uninstall

**Update**

```sh
brew update && brew upgrade clipbridge && open -a ClipBridge
```

Installed with `curl`? Run the install command again.

**Uninstall:** turn off **Start at login**, quit ClipBridge, then run `brew uninstall clipbridge`. With `curl`, delete `~/Applications/ClipBridge.app`.

## 🛠 How it works

A Swift menu-bar app on the Mac copies a small Java helper to the phone and runs it through ADB.

```mermaid
sequenceDiagram
    participant M as Mac app
    participant H as Phone helper
    M->>H: Copy helper to /data/local/tmp and start it (adb)
    H-->>M: helper ready
    Note over H: Phone copy triggers a clipboard listener
    H->>M: C base64-text
    Note over M: Writes it to the Mac clipboard
    Note over M: Checks the Mac clipboard every 0.5 s
    M->>H: C base64-text
    Note over H: Writes it to the phone clipboard
    opt Image switches turned on
        H->>M: I base64-image (new screenshot)
        M->>H: I base64-image (copied image)
        Note over H: Saves it to the gallery
    end
```

<details>
<summary><b>Design details</b></summary>

- **Why ADB?** Android only lets the app in focus or the default keyboard read the clipboard. The helper runs as the ADB shell user, which can read it in the background.
- **Transport.** Each item is one line over `adb shell`: `C <base64 text>` or `I <base64 image>`. The Mac sends `S 1` or `S 0` to start or stop watching for screenshots. The app uses `adb -d`, so it talks only to a USB device. ClipBridge has no networking code of its own. Base64 is an encoding, not encryption.
- **No loops.** Each side remembers the last text it synced and does not send it back.
- **Skipped.** Text marked sensitive on Android, concealed, transient or auto-generated items on the Mac, text over 100 KB and images over 10 MB. What was copied before connecting is not sent.
- **Reconnecting.** If the phone is unplugged or the helper stops, the Mac app retries every 3 seconds.
- **Limits.** The helper uses internal Android classes, so a phone maker or a new Android version can break it.

</details>

## 🩺 Troubleshooting

| Problem | What to check |
| --- | --- |
| **Waiting for phone** | Cable, USB debugging, and that you tapped **Allow**. Connect only one phone |
| **Connected**, but nothing syncs | Unlock the phone. Android blocks the clipboard while locked |
| Screenshots don't arrive | Turn on **Screenshots to Mac**. It looks in `Pictures/Screenshots` and `DCIM/Screenshots`, and sends only new ones |
| **helper error** | [Open an issue](https://github.com/Launch-Bit/clipbridge/issues) with that line, your phone model and Android version |
| **adb not found** | Run `brew install android-platform-tools` |

## 🤝 Contributing

Pull requests are welcome. Changes reach `main` only through a reviewed pull request.

1. Fork this repo and create a branch.
2. Make your change and run `./build.sh`. It needs Xcode, Java and the Android SDK (platform 36, build tools 36.0.0).
3. Test copy and paste in both directions on a real phone.
4. Open a pull request. Say which Mac, phone and Android version you tested.

Leave version numbers unchanged. Merging app changes into `main` publishes a release automatically. Label the pull request `minor` or `major` for a bigger version step, or `skip-notes` to leave it out of the release notes.

## 📄 License

[MIT](LICENSE)
