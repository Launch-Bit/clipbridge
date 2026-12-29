# ClipBridge (USB prototype)

## Install

    curl -fsSL https://raw.githubusercontent.com/Launch-Bit/clipbridge/main/dist/online-install.sh | bash

Then turn on USB debugging on the phone, connect the cable and tap Allow.
Everything you copy is synced, including passwords that apps do not mark as sensitive.
The app is not notarized by Apple.


Text clipboard sync between a Mac and an Android phone (14+) over USB with ADB.

    ./build.sh
    open build/ClipBridge.app   # menu-bar icon: status, pause, start at login, quit

To keep it, copy the app to /Applications before turning on Start at login.

Needs USB debugging on and this Mac authorised. No network, no app installed on the phone.
Skips text marked sensitive (Android) or concealed/transient (macOS). Unmarked secrets do sync.
If macOS asks about pasting from other apps, allow it for ClipBridge.
The app is ad-hoc signed, so macOS may ask again after a rebuild.

## Share with others

    ./package.sh    # makes dist/ClipBridge.zip (app + install.sh), no developer tools needed to install

## Release a new version

Commit your changes, then:

    ./release.sh 0.2.0
