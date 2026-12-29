#!/bin/bash
# Run by .github/workflows/release.yml: build, publish a GitHub release, update the brew cask.
# The next version is a patch bump, or minor/major if the merged pull request has that label.
set -euo pipefail
cd "$(dirname "$0")/.."
REPO="$GITHUB_REPOSITORY"
CASK="$TAP_DIR/Casks/clipbridge.rb"

released="$(sed -n 's/^  version "\(.*\)"/\1/p' "$CASK")"
tagged="$(git tag --list 'v*' --sort=-v:refname | head -1)"
last="$(printf '%s\n%s\n' "$released" "${tagged#v}" | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)"
IFS=. read -r major minor patch <<< "$last"

labels="$(gh api "repos/$REPO/commits/$GITHUB_SHA/pulls" --jq '.[].labels[].name')"
if grep -qx major <<< "$labels"; then major=$((major + 1)); minor=0; patch=0
elif grep -qx minor <<< "$labels"; then minor=$((minor + 1)); patch=0
else patch=$((patch + 1)); fi
version="$major.$minor.$patch"
echo "Releasing $version (previous $last)"

# Fail before publishing anything if the tap cannot be written to.
git -C "$TAP_DIR" push -q --dry-run origin HEAD:main

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $version" mac/Info.plist
./package.sh
sha="$(shasum -a 256 dist/ClipBridge.zip | cut -d' ' -f1)"

intro="## Install

\`\`\`sh
brew install --cask launch-bit/tap/clipbridge && open -a ClipBridge
\`\`\`

## Update

\`\`\`sh
brew update && brew upgrade clipbridge && open -a ClipBridge
\`\`\`

> The app is not notarized by Apple.
"
since=()
[ -n "$tagged" ] && since=(--notes-start-tag "$tagged")
gh release create "v$version" dist/ClipBridge.zip dist/install-clipbridge.sh dist/online-install.sh \
    --repo "$REPO" --target "$GITHUB_SHA" --title "ClipBridge $version" \
    --notes "$intro" --generate-notes ${since[@]+"${since[@]}"}

# If the cask cannot be updated, withdraw the release so that a rerun starts clean.
trap 'gh release delete "v$version" --repo "$REPO" --cleanup-tag --yes' ERR
sed -i '' \
    -e "s|^  version \".*\"|  version \"$version\"|" \
    -e "s|^  sha256 \".*\"|  sha256 \"$sha\"|" \
    -e "s|^  url \".*\"|  url \"https://github.com/$REPO/releases/download/v#{version}/ClipBridge.zip\"|" "$CASK"
ruby -c "$CASK" > /dev/null
git -C "$TAP_DIR" -c user.name=NitinDroid -c user.email=267288225+NitinDroid@users.noreply.github.com \
    commit -qam "ClipBridge $version"
git -C "$TAP_DIR" push -q origin HEAD:main
echo "Released $version"
