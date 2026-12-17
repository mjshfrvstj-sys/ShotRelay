#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
base="$HOME/Library/Application Support/ShotRelay"
agents="$HOME/Library/LaunchAgents"
plist="$agents/local.ShotRelay.plist"
if [[ -e "$base" || -e "$plist" || -L "$plist" ]]; then
  echo "ShotRelay installation files already exist. Leaving them unchanged." >&2
  exit 1
fi
mkdir -p "$agents" "$HOME/Library/Application Support"
stage=$(mktemp -d "$HOME/Library/Application Support/ShotRelay-build.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/ShotRelay.app"
exe=ShotRelay.app/Contents/MacOS/ShotRelay
if [[ -d ShotRelay.app ]]; then
  codesign --verify --strict ShotRelay.app
  cp -RX ShotRelay.app "$app"
  codesign --verify --strict "$app"
else
  mkdir -p "$app/Contents/MacOS"
  cp -X Info.plist "$app/Contents/"
swiftc -O main.swift -o "$stage/$exe"
xattr -cr "$app"
codesign --force --sign - "$app"
codesign --verify "$app"
fi
cp -X main.swift README.md Uninstall.command "$stage/"
plutil -replace ProgramArguments.0 -string "$base/$exe" -o "$stage/local.ShotRelay.plist" Agent.plist
mkdir -m 700 "$base"
mv "$stage"/* "$base/"
cp -n "$base/local.ShotRelay.plist" "$plist"
launchctl bootstrap "gui/$(id -u)" "$plist"
echo "ShotRelay installed. Choose Desktop in Screenshot Options."
