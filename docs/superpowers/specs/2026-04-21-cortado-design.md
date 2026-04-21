# Cortado — Design Spec

**Date:** 2026-04-21
**Status:** Approved for implementation

## Summary

Cortado is a minimal macOS menu-bar app that keeps the Mac awake for a chosen
duration (10 minutes to 24 hours) or indefinitely. It is designed as a
replacement for shell `caffeinate` invocations with a one-click UI.

The app is intentionally small: one Swift Package, one executable target, no
dependencies, no entitlements, no sandbox, no data collection, no network.

## Goals

- One-click "keep my Mac awake" for long-running tasks (uploads, downloads, AI).
- Preset durations with a clean menu-bar UI.
- Minimum permissions — no notification, accessibility, or full-disk prompts.
- Ship as a double-clickable `Cortado.app` that lives in `/Applications`.
- Visual polish worthy of daily use.

## Non-goals

- Running while the lid is closed (macOS hardware/power-policy concern, not
  software scope).
- Triggering on external conditions (battery level, specific apps running).
- Custom user-defined durations or a preference window — presets only.
- Syncing across Macs, cloud, or CLI companion. If needed later, add a URL
  scheme; not in v1.

## User experience

### Menu bar icon

- Inactive: SF Symbol `cup.and.saucer` (outline, template).
- Active: SF Symbol `cup.and.saucer.fill` (filled, template) followed by the
  remaining countdown rendered in `.system(size: 12, weight: .medium, design: .rounded).monospacedDigit()`
  — the monospaced-digit variant prevents width jitter as the countdown ticks.
- Active countdown formatting:
  - `< 60 min` → `"45m"`
  - `≥ 60 min` → `"2h"` or `"2h 15m"` (drop minutes when 0)
  - Indefinite → `"∞"`
- The icon itself auto-adapts to light/dark menu bars because it's a template
  image.

### Menu contents

```
Cortado — Active · 45m remaining            (header, disabled row)
──────────────────────────────────────
  Until I turn it off                       ⌘0
──────────────────────────────────────
  10 minutes                                ⌘1
  30 minutes                                ⌘2
  1 hour                                    ⌘3
  2 hours                                   ⌘4
  4 hours                                   ⌘5
  8 hours                                   ⌘6
  12 hours                                  ⌘7
  24 hours                                  ⌘8
──────────────────────────────────────
  Stop Cortado                              ⌘.
──────────────────────────────────────
  ☐ Activate on left-click
  ☑ Keep display awake too
  ☑ Launch at login
──────────────────────────────────────
  Quit Cortado                              ⌘Q
```

- The currently-active duration shows a leading checkmark (SF Symbol
  `checkmark`) instead of a blank gutter.
- "Stop Cortado" only appears when a session is active.
- Header text updates live: "Inactive", "Active · 45m remaining", or
  "Active · Indefinite".

### Click behavior

- Default: left-click opens the menu.
- If "Activate on left-click" is enabled:
  - Click when **inactive** → immediately start a session with the last-used
    duration (or 1 hour on first ever run).
  - Click when **active** → immediately stop.
  - Right-click / Option-click → opens the menu.

### App icon (Dock & Finder)

The `.app` bundle ships with a custom `.icns` file generated at build time by
a short Swift/Core Graphics script (`tools/make_icon.swift`). The icon is a
stylised cortado glass — cream espresso over milk with a subtle highlight —
rendered at 16 / 32 / 128 / 256 / 512 / 1024 pt with @1x and @2x variants and
packaged with `iconutil`. No external asset required.

## Architecture

Single Swift Package with one `executableTarget`:

```
cortado/
├── Package.swift
├── README.md
├── build.sh                          # builds Cortado.app bundle
├── tools/
│   └── make_icon.swift               # generates AppIcon.icns
├── Sources/Cortado/
│   ├── CortadoApp.swift              # @main, MenuBarExtra scene
│   ├── WakeController.swift          # IOKit IOPMAssertion wrapper
│   ├── TimerModel.swift              # countdown state machine
│   ├── Preferences.swift             # UserDefaults-backed @Observable
│   ├── LoginItem.swift               # SMAppService wrapper
│   ├── Duration.swift                # enum + formatting helpers
│   ├── MenuBarLabel.swift            # icon + countdown label view
│   └── MenuContent.swift             # the menu itself
├── Resources/
│   └── Info.plist                    # LSUIElement, bundle id, version
└── Tests/CortadoTests/
    ├── TimerModelTests.swift
    ├── PreferencesTests.swift
    └── DurationTests.swift
```

**Platform target:** macOS 14 (Sonoma) — gives us `MenuBarExtra`,
`SMAppService`, and modern `@Observable`.

### Component responsibilities

**`WakeController`** — Owns an `IOPMAssertionID?`.
- `start(keepDisplayAwake: Bool)` creates `PreventUserIdleSystemSleep` (always)
  plus `NoDisplaySleepAssertion` (when flag is true).
- `stop()` releases both.
- Idempotent: `start` while active is a no-op; `stop` while inactive is a no-op.
- Publishes `isActive: Bool`.

**`TimerModel`** — State machine.
- `start(duration: Duration, keepDisplayAwake: Bool)` sets `endDate` (nil for
  indefinite), starts a 1-second tick, calls `WakeController.start`.
- On each tick, recomputes `remainingSeconds`. When it hits 0, calls `stop()`.
- `stop()` invalidates the timer and calls `WakeController.stop`.
- Publishes `isActive: Bool`, `activeDuration: Duration?`, and
  `remainingSeconds: Int?` (nil for indefinite or inactive).

**`Preferences`** — UserDefaults-backed, `@Observable`.
- Keys: `activateOnLeftClick: Bool` (default false), `keepDisplayAwake: Bool`
  (default false — matches "system only by default"), `launchAtLogin: Bool`
  (default true), `lastUsedDuration: Duration` (default `.hours(1)`).

**`LoginItem`** — Thin wrapper around `SMAppService.mainApp`.
- On app launch, reconciles actual system state with the `launchAtLogin`
  preference.
- Toggling the menu checkbox calls `register()` / `unregister()`.

**`Duration`** — `enum` with cases
`.indefinite, .minutes(10), .minutes(30), .hours(1|2|4|8|12|24)` plus
`menuLabel: String`, `shortLabel: String` (for the menu bar), and
`seconds: TimeInterval?` (nil for indefinite). Codable for UserDefaults.

**`MenuBarLabel`** — SwiftUI `View` used as the `MenuBarExtra` label.
Renders `Image(systemName:)` + optional trailing `Text` with the monospaced
rounded font.

**`MenuContent`** — SwiftUI `View` rendered inside `MenuBarExtra`. Binds to
`TimerModel` and `Preferences`, emits actions.

**`CortadoApp`** — `@main App` that wires everything up and hosts the
`MenuBarExtra` scene.

### Sleep-prevention technique

`IOPMAssertionCreateWithName` is the Apple API used by `caffeinate` itself.
Two assertion types:

| Assertion | What it prevents |
|---|---|
| `kIOPMAssertPreventUserIdleSystemSleep` | System idle sleep (CPU/network stay alive). Always created when active. |
| `kIOPMAssertionTypeNoDisplaySleep` | Display sleep. Only created when "Keep display awake too" is on. |

Both are released on stop. If the process dies, macOS automatically releases
them — no stuck state.

### Data flow

```
User picks "2 hours" in menu
  → MenuContent.onDuration(.hours(2))
  → TimerModel.start(.hours(2), keepDisplayAwake: prefs.keepDisplayAwake)
  → WakeController.start(keepDisplayAwake:)
  → IOPMAssertionCreateWithName × 1 or 2
  → TimerModel starts 1 s tick, publishes remainingSeconds
  → MenuBarLabel and MenuContent observe → re-render

Tick reaches 0
  → TimerModel.stop()
  → WakeController.stop() → assertions released
  → icon flips to outline, countdown disappears
```

### Error handling

- `IOPMAssertionCreateWithName` returns an `IOReturn`. On non-success the
  controller stays inactive and the UI does not flip to active. No modal, no
  toast. This is essentially unreachable; handled only for robustness.
- `SMAppService.register()` can throw. On failure the menu checkbox reverts
  and a single `os_log` line is written. No user-facing error surface.

## Testing

Unit tests (`swift test`) for the three headless components:

- **`WakeControllerTests`** — double-start is idempotent; stop without start
  is a no-op; `isActive` tracks correctly. Uses a protocol-seam so the IOKit
  call is replaced by a fake in tests.
- **`TimerModelTests`** — reaching zero triggers stop; indefinite mode leaves
  `remainingSeconds` nil forever; `remainingMinutes` math rounds correctly.
  Injects a fake clock and a fake `WakeController`.
- **`PreferencesTests`** — round-trip through a named `UserDefaults` suite.
- **`DurationTests`** — label formatting at 45 min, 2 h, 2 h 15 m, indefinite.

UI is verified by manual smoke test: build, drag to `/Applications`, run,
exercise every menu item.

## Distribution

`./build.sh`:
1. Runs `swift build -c release --arch arm64 --arch x86_64` (universal).
2. Runs `tools/make_icon.swift` to generate `AppIcon.icns`.
3. Assembles `build/Cortado.app/Contents/{MacOS,Resources}` with the binary,
   `Info.plist`, and `AppIcon.icns`.
4. Prints next-step instructions: drag to `/Applications`.

`Info.plist` includes:
- `CFBundleIdentifier = com.moghtaderi.cortado`
- `CFBundleName = Cortado`
- `CFBundleShortVersionString = 1.0.0`
- `LSUIElement = true` (no Dock icon)
- `LSMinimumSystemVersion = 14.0`
- `NSHumanReadableCopyright`

No code signing in v1. macOS Gatekeeper will prompt once; right-click →
Open dismisses it. Adding `codesign --sign -` (ad-hoc) is a one-line addition
later.

## Rollout plan

Single release, built locally, installed once. If anything is wrong, rebuild
and replace the bundle.

## Open questions

None. Design approved 2026-04-21.
