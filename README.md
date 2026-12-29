# ClipBridge

Copy text on your Android phone and paste it on your Mac, and the reverse, over a USB cable.

No app to install on the phone, no account and no server.

## Requirements

- A Mac with macOS 13 or later
- An Android phone with Android 14 or later
- A USB data cable

Tested with a Pixel 6a and a Samsung Galaxy S25, both on Android 17. Other phones and Intel Macs are untested.

## Install

### 1. On the Mac

With Homebrew:

```sh
brew install --cask launch-bit/tap/clipbridge && open -a ClipBridge
```

With Homebrew, without admin rights:

```sh
brew install --cask --appdir=~/Applications launch-bit/tap/clipbridge && open -a ClipBridge
```

Without Homebrew:

```sh
curl -fsSL https://raw.githubusercontent.com/Launch-Bit/clipbridge/main/dist/online-install.sh | bash
```

Answer `y` to any questions.

### 2. On the phone (once)

1. Open **Settings > About phone** and tap **Build number** 7 times.
2. Open **Developer options** and turn on **USB debugging**.
3. Connect the phone to the Mac and tap **Allow**.

Menu names differ a little between phone brands.

### 3. Use it

A clipboard icon appears in the menu bar. When it says **Connected**, copy on one device and paste on the other.

If macOS asks about pasting from other apps, allow it.

| Menu item | What it does |
| --- | --- |
| Pause syncing | Stops syncing in both directions |
| Start at login | Opens ClipBridge when you log in |
| Quit ClipBridge | Closes the app |

## Update

Homebrew:

```sh
brew update && brew upgrade clipbridge && open -a ClipBridge
```

Without Homebrew, run the `curl` install command again.

## Uninstall

Turn off **Start at login** and quit ClipBridge. Then run `brew uninstall clipbridge`, or delete `~/Applications/ClipBridge.app` if you installed with `curl`.

## Before you use it

- **Everything you copy is synced**, including passwords that an app does not mark as sensitive.
- **USB debugging gives your Mac broad control of your phone.** Only allow computers you trust.
- The app is not notarized by Apple. The installers remove the macOS download flag so that it can open.
- Company-managed Macs and phones may block it.

## Troubleshooting

| Problem | What to check |
| --- | --- |
| Menu says **Waiting for phone** | Cable, USB debugging, and that you tapped **Allow**. Connect only one phone |
| Menu says **Connected** but nothing syncs | Unlock the phone. Android blocks the clipboard while it is locked |
| Menu says **helper error** | Please open an issue with that line, your phone model and Android version |
| Menu says **adb not found** | Run `brew install android-platform-tools` |

## How it works

ClipBridge has two parts:

- **Mac app** (Swift, `mac/main.swift`): the menu-bar app.
- **Phone helper** (Java, `android/`): a small program the Mac app copies to the phone and runs through ADB.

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
```

**Why ADB?** Android only lets the app in focus or the default keyboard read the clipboard. The helper runs as the ADB shell user, which has permission to read it in the background.

**Transport.** Each clipboard item is one line, `C <base64 text>`, sent over the input and output of `adb shell`. The app uses `adb -d`, so it talks only to a USB device. ClipBridge has no networking code of its own. Base64 is an encoding, not encryption.

**No loops.** Each side remembers the last text it synced and does not send it back.

**What is skipped.** Text marked sensitive on Android, items marked concealed, transient or auto-generated on the Mac, anything that is not plain text, and text over 100 KB. Whatever was on the clipboard before connecting is not sent.

**Reconnecting.** If the phone is unplugged or the helper stops, the Mac app retries every 3 seconds.

The helper uses internal Android classes, so a phone maker or a new Android version can break it.

## Development

Building needs Xcode, and the Android SDK (platform 36, build tools 36.0.0) with Java.

```sh
./build.sh      # build/ClipBridge.app, universal (Apple silicon and Intel)
./package.sh    # installers in dist/
```

## Contributing

Pull requests are welcome. Changes reach `main` only through a reviewed pull request.

1. Fork this repo and create a branch.
2. Make your change and run `./build.sh`.
3. Test copy and paste in both directions on a real phone.
4. Open a pull request. Say which Mac, phone and Android version you tested.

Leave `dist/` and version numbers unchanged. The maintainer updates them when releasing.

## License

[MIT](LICENSE)
