#!/bin/bash
# Installs ClipBridge for the current user. No admin rights, Xcode or Android Studio needed.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SDK="$HOME/Library/Android/sdk"

if [ ! -x "$SDK/platform-tools/adb" ] && [ ! -x /opt/homebrew/bin/adb ] && [ ! -x /usr/local/bin/adb ]; then
    echo "Downloading adb from Google (Android SDK Platform-Tools)."
    echo "Its terms: https://developer.android.com/studio/releases/platform-tools"
    if [ -t 0 ]; then read -r -p "Continue? [y/N] " answer
    else read -r -p "Continue? [y/N] " answer </dev/tty; fi
    [[ "$answer" == [yY]* ]] || exit 1
    tmp="$(mktemp -d)"
    curl -fL https://dl.google.com/android/repository/platform-tools-latest-darwin.zip -o "$tmp/pt.zip"
    mkdir -p "$SDK"
    unzip -q -o "$tmp/pt.zip" -d "$SDK"
    rm -rf "$tmp"
fi

mkdir -p "$HOME/Applications"
pkill -f "$HOME/Applications/ClipBridge.app/Contents/MacOS/ClipBridge" 2>/dev/null && sleep 1 || true
rm -rf "$HOME/Applications/ClipBridge.app"
cp -R "$HERE/ClipBridge.app" "$HOME/Applications/"
# This app is not notarized by Apple. Clearing the download flag lets macOS open it.
xattr -dr com.apple.quarantine "$HOME/Applications/ClipBridge.app" 2>/dev/null || true
[ -n "${NO_OPEN:-}" ] || open "$HOME/Applications/ClipBridge.app"

cat <<'MSG'

ClipBridge is installed and shows a clipboard icon in the menu bar.

On the Android phone (14 or later), once:
  1. Settings > About phone: tap "Build number" 7 times.
  2. Settings > System > Developer options: turn on "USB debugging".
  3. Connect the USB cable and tap "Allow" on the phone.

If macOS asks about pasting from other apps, allow it.
Use "Start at login" in the menu to launch it automatically.
MSG
