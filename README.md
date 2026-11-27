<div align="center">

<img src="docs/icon.png" width="128" height="128" alt="Cortado app icon" />

# Cortado

**A native macOS menu bar app for sleep prevention and mouse jiggling.**

Pick a duration, hit go. Cortado prevents idle sleep so your uploads, downloads,
and long-running AI jobs keep working while you step away from the keyboard.

[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-000000?style=flat-square&logo=apple&logoColor=white)](https://support.apple.com/macos)
[![Swift 6](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-3178C6?style=flat-square)](LICENSE)

</div>

---

## Features

- **Preset durations** — 10 min, 30 min, 1 / 2 / 4 / 8 / 12 / 24 hours, or indefinite.
- **Live countdown in the menu bar** — `☕ 45m`, `☕ 2h 15m`, or `☕ ∞`.
- **Keep the display awake too** (optional toggle, live — flip it any time during a session).
- **Launch at login** — on by default; uncheck in the menu to turn off.
- **Keyboard shortcuts** — ⌘0–⌘8 for durations, ⌘. to stop, ⌘Q to quit.
- **Mouse jiggler** — choose an interval, distance, and duration. Jiggling pauses during input and on the lock screen.
- **Accessibility on demand** — required for jiggling. Sleep prevention works without it.
- **Tiny and native** — one Swift Package, no third-party dependencies, universal binary (Apple Silicon + Intel).

## Why another one?

macOS already ships `caffeinate(1)`. It's great, except you have to open Terminal, remember the flags, and remember to kill it. Cortado wraps the same underlying API (`IOPMAssertionCreateWithName`) in a menu bar that's faster to reach than your shell alias — and it shows you how much time is left.

Inspired by [Lungo](https://sindresorhus.com/lungo) and the original [Caffeine](https://web.archive.org/web/*/lightheadsw.com/caffeine/).

## Install

### Build from source (one command)

```sh
git clone https://github.com/austinmaddison/cortado.git
cd cortado
./build.sh
```

This produces `build/Cortado.app`. Drag it to `/Applications` and open it once from Finder (right-click → Open the first time, because it's ad-hoc signed).

The script defaults to ad-hoc signing. Set `CODESIGN_IDENTITY` to a local signing identity to maintain a consistent signing identity across builds. macOS may require a new Accessibility grant after an ad-hoc rebuild or move.

## Usage

Click the cup in your menu bar and pick a duration to prevent sleep.

| Action              | Shortcut |
| ------------------- | -------- |
| Until I turn it off | ⌘0       |
| 10 minutes          | ⌘1       |
| 30 minutes          | ⌘2       |
| 1 hour              | ⌘3       |
| 2 hours             | ⌘4       |
| 4 hours             | ⌘5       |
| 8 hours             | ⌘6       |
| 12 hours            | ⌘7       |
| 24 hours            | ⌘8       |
| Stop Cortado        | ⌘.       |
| Quit Cortado        | ⌘Q       |

To verify Cortado is actually keeping your Mac awake, run:

```sh
pmset -g assertions | grep Cortado
```

You'll see `PreventUserIdleSystemSleep` (always) and, if you've enabled "Keep display awake too", also `PreventUserIdleDisplaySleep`.

### Mouse jiggler

Turn on **Mouse Jiggling** in the menu. The first nudge happens after three idle seconds. By default, Cortado then nudges the cursor five screen points every 15 seconds for one hour. Change those settings under **Mouse Jiggler Settings** before starting a session.

If Cortado needs Accessibility access, the toggle stays on and opens **Privacy & Security → Accessibility**. Enable Cortado there, or add `/Applications/Cortado.app` with the **+** button. If macOS rejects an existing grant after an ad-hoc update, remove the old Cortado entry and add the installed copy again. The session starts automatically once access is available. If Cortado still shows a permission pause after you re-add it, quit and reopen Cortado, then turn Mouse Jiggling back on.

You can start and stop sleep prevention and jiggling independently. A due jiggle waits for released mouse buttons, three seconds of input idle time, and an unlocked session. Once started, finite sessions keep counting while paused. Settings persist across launches.

## How it works

Cortado uses Apple's [`IOPMAssertionCreateWithName`](https://developer.apple.com/documentation/iokit/1557134-iopmassertioncreatewithname) — the same API that `caffeinate(1)` calls internally. Two assertion types are used:

| Assertion                           | When                             | Prevents                                      |
| ----------------------------------- | -------------------------------- | --------------------------------------------- |
| `PreventUserIdleSystemSleep`        | always while active              | CPU, network, and background tasks from sleeping |
| `PreventUserIdleDisplaySleep`       | only with "Keep display awake too" | the screen from dimming                       |

If Cortado crashes or is force-quit, macOS automatically releases its assertions — no stuck state.

## Development

```sh
swift build            # debug build
swift test             # run the unit tests
swift run Cortado      # run unbundled (useful while iterating)
./build.sh             # build the real Cortado.app
```

### Project layout

```
Sources/Cortado/
  CortadoApp.swift      # @main, MenuBarExtra scene
  Duration.swift        # preset enum + label formatting
  Preferences.swift     # @Observable UserDefaults wrapper
  WakeController.swift  # IOKit IOPMAssertion wrapper (+ fake for tests)
  TimerModel.swift      # countdown state machine
  LoginItem.swift       # SMAppService wrapper
  MenuBarLabel.swift    # menu-bar icon + countdown view
  MenuContent.swift     # the dropdown menu
  JiggleController.swift # independent session scheduling and pause rules
  MouseJiggleInput.swift # native HID activity and Core Graphics events
Resources/Info.plist    # LSUIElement, bundle metadata
tools/MakeIcon.swift    # generates AppIcon.icns from Core Graphics
```

### Tech

- Swift 6 with strict concurrency
- SwiftUI `MenuBarExtra` + `@Observable`
- IOKit `IOPMAssertion` for sleep prevention
- `SMAppService.mainApp` for launch-at-login
- Swift Testing for unit tests
- Core Graphics for the app icon — no external asset files

No third-party dependencies. No Xcode project file — open `Package.swift` in Xcode or just `swift test` from the command line.

## Contributing

PRs welcome. If the change is small, send it. If it's big, open an issue first so we can talk through it. Please run `swift test` before opening a PR.

Good first-issue candidates:
- Signed / notarized release builds
- Localization
- A `cortado(1)` CLI companion
- Menu bar countdown formatting options

## Credits

- Cortado was created by [Reza Moghtaderi](https://github.com/moghtaderi/cortado).
- The cursor nudge and HID idle sampling are adapted from [AlwaysJiggle](https://github.com/ncesar/alwaysjiggle) by César Nascimento. See [third-party notices](THIRD-PARTY-NOTICES).
- Inspired by [Lungo](https://sindresorhus.com/lungo) by Sindre Sorhus.
- Icon concept supplied by [@moghtaderi](https://github.com/moghtaderi), redrawn in Core Graphics so it stays crisp at every size from 16×16 to 1024×1024.

## License

[MIT](LICENSE) — do whatever you want with it.
