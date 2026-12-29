#!/bin/sh
# Builds the app and makes dist/ClipBridge.zip to send to others.
set -e
cd "$(dirname "$0")"
./build.sh
rm -rf dist && mkdir -p dist/ClipBridge
cp -R build/ClipBridge.app installer/install.sh installer/README.txt dist/ClipBridge/
ditto -c -k --keepParent dist/ClipBridge dist/ClipBridge.zip
rm -rf dist/ClipBridge

# Single-file installer: a small script with the zip appended to it.
ONE=dist/install-clipbridge.sh
cat > "$ONE" <<'HEADER'
#!/bin/bash
set -euo pipefail
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
sed -n '/^__PAYLOAD__$/,$p' "$0" | tail -n +2 | base64 -D > "$T/payload.zip"
ditto -x -k "$T/payload.zip" "$T"
bash "$T/ClipBridge/install.sh"
exit 0
__PAYLOAD__
HEADER
base64 -i dist/ClipBridge.zip >> "$ONE"

cp installer/online-install.sh dist/
