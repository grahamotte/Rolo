# Rolo

Rolo is a window switcher for macOS. Swipe up or down with three fingers on the trackpad and a rolodex of the windows on your current desktop rolls past a fixed highlight; lift your fingers to switch to the highlighted window. A quick flick moves exactly one window, and holding and sliding moves further. Hold fn to see the list, or press fn+up/down to switch right away. Rolo lives in the menu bar, where Settings turns each trigger and the trackpad haptics on or off and quits Rolo until the next login.

## Install

```sh
brew install grahamotte/tap/rolo
open -a Rolo
```

Opening Rolo registers it to run at login. Grant it Accessibility in System Settings > Privacy & Security > Accessibility when macOS asks; Rolo needs it to catch fn+up/down and to switch windows. Its log is at `~/Library/Logs/rolo.log`.

To stop Rolo running at login, turn it off in System Settings > General > Login Items, or run `/Applications/Rolo.app/Contents/MacOS/Rolo --unregister` before uninstalling.

Rolo uses private macOS APIs (MultitouchSupport for raw trackpad touches and SkyLight for desktops and window activation), so it is distributed through Homebrew and GitHub releases, never the Mac App Store.

## Development

Rolo is based on [Code Moto](https://github.com/grahamotte/CodeMoto). Install mise, Xcode, and PostgreSQL, have PostgreSQL running locally, then:

| Command | Purpose |
| --- | --- |
| `mise install` | Install the pinned tool versions |
| `mise test` | Run every test suite, including the Swift `RoloCore` tests |
| `mise simulate macos` | Build and launch the Debug app beside the installed one |
| `mise app:debug "preview\|/tmp/rolo"` | Show the list in the running Debug app and write before/after PNGs to `/tmp/rolo` |
| `mise xcode` | Open the Xcode project |
| `mise publish` | Sign, notarize, release, and update the Homebrew cask; follow [runbooks/publish.md](runbooks/publish.md) |

The tuning constants for the gesture and the list's look are in [`apps/apple/App/Tuning.swift`](apps/apple/App/Tuning.swift). See [AGENTS.md](AGENTS.md) for how the app is put together and the contribution rules.
