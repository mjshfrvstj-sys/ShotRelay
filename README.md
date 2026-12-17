# ShotRelay

Save a macOS screenshot to your Desktop and paste it with **⌘V**. ShotRelay copies the image itself, so you can paste it into a chat, email, or document while keeping the original file.

Use **⇧⌘3** for the full screen, **⇧⌘4** for a selection (press Space for a window), or **⇧⌘5** for the toolbar. The floating thumbnail and Markup still work. Copying happens when macOS saves the file, so finish editing or swipe the thumbnail away before pasting.

## [Download ShotRelay for Mac ↓](https://github.com/mjshfrvstj-sys/ShotRelay/releases/latest/download/ShotRelay-macOS.zip)

Apple Silicon and Intel • Built for macOS 13 or later • No developer tools required

1. Unzip the download and double-click **Install ShotRelay**. Choose **Install**.
2. Allow Desktop access if prompted. Press **⇧⌘5** and choose **Options → Save to → Desktop**.
3. Take a screenshot, wait for it to save, then press **⌘V** in Notes.

The installer is ad hoc signed and not notarized. If macOS blocks it, review the source and verify the release checksum before deciding whether to allow it in **System Settings → Privacy & Security → Open Anyway**. Existing installations are left alone.

## Build from source

Tested on Apple Silicon with macOS 27.3. Building requires Xcode or Apple’s Command Line Tools with Swift. Run these commands as your normal user in Terminal.

```sh
git clone https://github.com/mjshfrvstj-sys/ShotRelay.git
cd ShotRelay
./install.sh
```

Choose **⇧⌘5 → Options → Save to → Desktop**. Allow Desktop access if prompted. Take a small selection screenshot, wait for the file to appear, then paste into Notes to verify.

The installer builds and signs the app locally, installs it under `~/Library/Application Support/ShotRelay`, and loads `~/Library/LaunchAgents/local.ShotRelay.plist` for automatic startup at login. It leaves keyboard shortcuts and screenshot preferences unchanged and stops if an installation already exists.

## How it works

A Swift process listens for Desktop directory events without polling. It ignores files present at startup, checks new images for Apple’s `kMDItemIsScreenCapture` metadata, and retries while metadata or file contents settle. It decodes the image to verify it and copies original PNG bytes or converts other decodable formats to full-resolution PNG.

The watcher uses only native frameworks. It needs no network connection, Accessibility, Full Disk Access, or Screen Recording permission. Screenshots enter the normal system clipboard, where clipboard managers may retain them.

## Limits and troubleshooting

- Only newly saved Desktop images qualify. Control-modified shortcuts and clipboard-only destinations bypass the watcher. Folder organizers can move a file before it is copied.
- Missing capture metadata, files created more than 30 seconds before detection, or writes taking longer than the roughly nine-second retry window can prevent copying. A new duplicate retaining capture metadata can qualify.
- The newest capture wins in a burst. A clipboard change detected during processing cancels a pending copy. Changes before file detection or in the brief interval between checking and writing can still be overwritten.

## Manage

Pause until login, then resume manually if desired.

```sh
launchctl bootout "gui/$(id -u)/local.ShotRelay"
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/local.ShotRelay.plist"
```

To uninstall, double-click **Uninstall.command** in the installed ShotRelay folder. It checks the agent configuration, unloads the watcher and moves both the installation folder and login agent to Trash.
