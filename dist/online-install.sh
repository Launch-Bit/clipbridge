#!/bin/bash
# curl -fsSL https://raw.githubusercontent.com/Launch-Bit/clipbridge/main/dist/online-install.sh | bash
set -euo pipefail
# Folder that holds ClipBridge.zip.
BASE_URL="${CLIPBRIDGE_URL:-https://raw.githubusercontent.com/Launch-Bit/clipbridge/main/dist}"

main() {
    T="$(mktemp -d)"
    trap 'rm -rf "$T"' EXIT
    curl -fsSL "$BASE_URL/ClipBridge.zip" -o "$T/ClipBridge.zip"
    ditto -x -k "$T/ClipBridge.zip" "$T"
    bash "$T/ClipBridge/install.sh"
}
# Called last, so a half-downloaded script does nothing.
main
