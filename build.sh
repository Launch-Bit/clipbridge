#!/bin/sh
# Builds the phone helper (build/helper.jar) and the Mac program (build/ClipBridge.app).
set -e
cd "$(dirname "$0")"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
rm -rf build && mkdir -p build/classes
javac --release 11 -cp "$SDK/platforms/android-36/android.jar" -d build/classes android/dev/clipbridge/Helper.java
"$SDK/build-tools/36.0.0/d8" --min-api 34 --lib "$SDK/platforms/android-36/android.jar" \
    --output build/helper.jar $(find build/classes -name '*.class')
APP=build/ClipBridge.app/Contents
mkdir -p "$APP/MacOS" "$APP/Resources"
# Universal binary (Apple silicon and Intel), macOS 13 or later.
for arch in arm64 x86_64; do
    swiftc -O -target $arch-apple-macos13.0 mac/main.swift mac/MenuViews.swift mac/Wireless.swift -o build/ClipBridge-$arch
done
lipo -create build/ClipBridge-arm64 build/ClipBridge-x86_64 -output "$APP/MacOS/ClipBridge"
cp build/helper.jar "$APP/Resources/"
cp mac/Info.plist "$APP/"
codesign --force --sign - build/ClipBridge.app
