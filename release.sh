#!/bin/bash
# Publishes a new version:  ./release.sh 0.2.0
# Commit your code changes first. Needs the tap repo next to this one (../homebrew-tap).
set -euo pipefail
cd "$(dirname "$0")"
TAP="${TAP_DIR:-../homebrew-tap}"
CASK="$TAP/Casks/clipbridge.rb"
BASE="${ZIP_BASE:-https://github.com/Launch-Bit/clipbridge/raw}"
VERSION="${1:-}"

die() { echo "release: $*" >&2; exit 1; }

# Check everything before changing anything.
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "usage: ./release.sh 0.2.0"
[ -f "$CASK" ] || die "cask not found at $CASK"
! grep -q "version \"$VERSION\"" "$CASK" || die "version $VERSION is already released"
for repo in . "$TAP"; do
    [ -z "$(git -C "$repo" status --porcelain)" ] || die "commit or discard changes in $repo first"
    [ "$(git -C "$repo" branch --show-current)" = main ] || die "$repo is not on main"
    [[ "$(git -C "$repo" config user.email)" == *@users.noreply.github.com ]] ||
        die "$repo would commit with a non-private email; set user.email to your GitHub no-reply address"
    git -C "$repo" fetch -q origin
    git -C "$repo" merge-base --is-ancestor origin/main HEAD || die "$repo is behind GitHub; run git pull"
done

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" mac/Info.plist
./package.sh
git add mac/Info.plist dist/ClipBridge.zip dist/online-install.sh
git commit -qm "Release $VERSION"
git push -q origin main
REV="$(git rev-parse HEAD)"

# The checksum must match what users will download, so check the published file.
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
curl -fsSL --retry 5 --retry-delay 3 --retry-all-errors "$BASE/$REV/dist/ClipBridge.zip" -o "$T/published.zip"
SHA="$(shasum -a 256 "$T/published.zip" | cut -d' ' -f1)"
[ "$SHA" = "$(shasum -a 256 dist/ClipBridge.zip | cut -d' ' -f1)" ] || die "published zip differs from the local build"

sed -i '' \
    -e "s|^  version \".*\"|  version \"$VERSION\"|" \
    -e "s|^  sha256 \".*\"|  sha256 \"$SHA\"|" \
    -e "s|/raw/[0-9a-f]\{40\}/|/raw/$REV/|" "$CASK"
for line in "version \"$VERSION\"" "sha256 \"$SHA\"" "/raw/$REV/"; do
    grep -qF "$line" "$CASK" || die "cask was not updated: $line"
done
ruby -c "$CASK" >/dev/null
git -C "$TAP" commit -qam "ClipBridge $VERSION"
git -C "$TAP" push -q origin main
echo "Released $VERSION. Users upgrade with: brew upgrade --cask clipbridge"
