# Cortado

A minimal macOS menu-bar app that keeps your Mac awake while long-running
tasks — uploads, downloads, AI jobs — are in progress. Named after the
espresso-and-milk drink. Related in spirit to [Lungo](https://sindresorhus.com/lungo)
and Caffeine; built deliberately small.

## Install

```sh
./build.sh
```

This produces `build/Cortado.app`. Drag it into `/Applications`, then open it
from Finder once so macOS stops questioning an ad-hoc signed build.

## Features

- Preset durations: **10 min / 30 min / 1 h / 2 h / 4 h / 8 h / 12 h / 24 h**,
  plus **Until I turn it off**
- Live countdown in the menu bar, rounded to the minute (`☕ 45m`, `☕ 2h 15m`,
  or `☕ ∞` for indefinite)
- Optional **Keep display awake too** checkbox (default: system-only)
- Optional **Activate on left-click** (surfaces a one-click "Start now" row
  using your last-used duration)
- **Launch at login** on by default — toggleable in the menu
- Keyboard shortcuts: ⌘0 indefinite · ⌘1–⌘8 presets · ⌘. stop · ⌘Q quit

## Requirements

- macOS 14 (Sonoma) or later
- No entitlements, no notifications, no network, no data collection
- No code signing certificate required for personal use

## How it works

`IOPMAssertionCreateWithName` — the same Apple API `caffeinate` uses under the
hood. Two assertion types are used:

| Assertion | When | Effect |
|---|---|---|
| `PreventUserIdleSystemSleep` | always when active | CPU, network, background jobs stay alive |
| `NoDisplaySleep` | only if "Keep display awake too" is on | Screen stays lit |

If the process dies, macOS automatically releases any assertions it held — no
stuck state.

## Development

```sh
swift build           # debug build
swift test            # run the 23-test unit suite
swift run Cortado     # run unbundled (no icon in /Applications)
./build.sh            # build the real Cortado.app
```

Structure:

```
Sources/Cortado/
  CortadoApp.swift     — @main, MenuBarExtra scene
  Duration.swift       — preset enum + formatting
  Preferences.swift    — @Observable UserDefaults wrapper
  WakeController.swift — IOKit IOPMAssertion wrapper
  TimerModel.swift     — countdown state machine
  LoginItem.swift      — SMAppService wrapper
  MenuBarLabel.swift   — menu-bar icon + countdown view
  MenuContent.swift    — the dropdown menu
Resources/Info.plist   — LSUIElement, bundle metadata
tools/MakeIcon.swift   — generates AppIcon.icns at build time
```

## License

MIT.
