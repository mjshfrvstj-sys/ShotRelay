#!/bin/bash
set -eu
base="$HOME/Library/Application Support/ShotRelay"
plist="$HOME/Library/LaunchAgents/local.ShotRelay.plist"
cd "$base"
cmp "$plist" local.ShotRelay.plist
launchctl bootout "gui/$(id -u)/local.ShotRelay" 2>/dev/null || true
if launchctl print "gui/$(id -u)/local.ShotRelay" >/dev/null 2>&1; then exit 1; fi
dest=$(mktemp -d "$HOME/.Trash/ShotRelay.XXXXXX")
mv "$plist" "$dest/"
cd "$HOME/Library/Application Support"
mv "$base" "$dest/"
echo "ShotRelay moved to Trash. No screenshot preferences were changed."
