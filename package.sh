#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bundle="$tmp/Install ShotRelay.app"
res="$bundle/Contents/Resources"
app="$res/ShotRelay.app"
mkdir -p "$bundle/Contents/MacOS" "$app/Contents/MacOS"
cp -X Info.plist "$app/Contents/"
cp -X Agent.plist README.md main.swift install.sh Uninstall.command "$res/"
info="$bundle/Contents/Info.plist"
cp -X Info.plist "$info"
plutil -replace CFBundleExecutable -string Installer "$info"
plutil -replace CFBundleIdentifier -string local.ShotRelay.Installer "$info"
plutil -replace CFBundleName -string 'Install ShotRelay' "$info"
plutil -remove LSUIElement "$info"
plutil -remove NSDesktopFolderUsageDescription "$info"
plutil -insert LSMinimumSystemVersion -string 13.0 "$info"
build() {
  for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macosx13.0" "$1" -o "$tmp/$arch"
  done
  lipo -create "$tmp/arm64" "$tmp/x86_64" -output "$2"
}
build main.swift "$app/Contents/MacOS/ShotRelay"
build Installer.swift "$bundle/Contents/MacOS/Installer"
sign=(-s -)
if [[ -n "${DEVELOPER_ID:-}" ]]; then
  sign=(-s "$DEVELOPER_ID" --timestamp --options runtime)
fi
codesign -f "${sign[@]}" "$app"
codesign -f "${sign[@]}" "$bundle"
codesign --verify --deep --strict "$bundle"
(cd "$tmp" && zip -Xqr archive.zip 'Install ShotRelay.app')
cp "$tmp/archive.zip" ShotRelay-macOS.zip
