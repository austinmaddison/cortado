import SwiftUI
import AppKit
import CoreGraphics

struct MenuContent: View {
    @Bindable var timer: TimerModel
    @Bindable var prefs: Preferences
    let jiggler: JiggleController
    let onDurationSelected: (Duration) -> Void
    let onStop: () -> Void
    let onKeepDisplayAwakeChanged: (Bool) -> Void
    let onLaunchAtLoginChanged: (Bool) -> Void

    var body: some View {
        Text(headerText)
            .font(.system(size: 12, weight: .medium))

        Divider()

        ForEach(Array(Duration.allPresets.enumerated()), id: \.offset) { index, preset in
            durationRow(preset: preset, shortcutIndex: index)
            if case .indefinite = preset { Divider() }
        }

        if timer.isActive {
            Divider()
            Button("Stop Cortado") { onStop() }
                .keyboardShortcut(".", modifiers: .command)
        }

        Divider()

        Toggle("Mouse Jiggling", isOn: Binding(
            get: { jiggler.isActive },
            set: { enabled in
                if enabled {
                    jiggler.start(prefs: prefs)
                    if jiggler.status == .permission {
                        openAccessibilitySettings()
                    }
                } else {
                    jiggler.stop()
                }
            }
        ))
        if jiggler.isActive && jiggler.status != .running {
            Text(jiggler.status.rawValue)
        } else if !jiggler.isActive && !CGPreflightPostEventAccess() {
            Text("Accessibility permission required for jiggling")
        }
        jiggleSettings

        Divider()

        Toggle("Keep display awake too", isOn: Binding(
            get: { prefs.keepDisplayAwake },
            set: { newValue in
                prefs.keepDisplayAwake = newValue
                onKeepDisplayAwakeChanged(newValue)
            }
        ))
        Toggle("Launch at login", isOn: Binding(
            get: { prefs.launchAtLogin },
            set: { newValue in
                prefs.launchAtLogin = newValue
                onLaunchAtLoginChanged(newValue)
            }
        ))

        Divider()

        Button("Quit Cortado") {
            jiggler.stop()
            NSApplication.shared.terminate(nil)
        }
            .keyboardShortcut("q", modifiers: .command)
    }

    private var jiggleSettings: some View {
        Menu("Mouse Jiggler Settings") {
            Picker("Interval", selection: $prefs.jiggleInterval) {
                ForEach(Preferences.jiggleIntervals, id: \.self) { seconds in
                    Text("\(seconds) seconds").tag(seconds)
                }
            }
            .disabled(jiggler.isActive)
            Picker("Distance", selection: $prefs.jiggleDistance) {
                ForEach(Preferences.jiggleDistances, id: \.self) { points in
                    Text(points == 1 ? "1 point" : "\(points) points").tag(points)
                }
            }
            .disabled(jiggler.isActive)
            Picker("Session Duration", selection: $prefs.jiggleDuration) {
                ForEach(Duration.allPresets, id: \.self) { duration in
                    Text(duration.menuLabel).tag(duration)
                }
            }
            .disabled(jiggler.isActive)

            Button("Open Accessibility Settings…") {
                openAccessibilitySettings()
            }
        }
    }

    private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    private var headerText: String {
        guard timer.isActive else { return "Cortado — Inactive" }
        if case .indefinite = timer.activeDuration { return "Cortado — Active · Indefinite" }
        if let s = timer.remainingSeconds {
            return "Cortado — Active · \(Duration.formatShort(remainingSeconds: s)) remaining"
        }
        return "Cortado — Active"
    }

    @ViewBuilder
    private func durationRow(preset: Duration, shortcutIndex: Int) -> some View {
        let isActive = timer.isActive && timer.activeDuration == preset
        let label = isActive ? "✓ \(preset.menuLabel)" : preset.menuLabel
        let button = Button(label) { onDurationSelected(preset) }
        if let key = shortcutKey(for: shortcutIndex) {
            button.keyboardShortcut(key, modifiers: .command)
        } else {
            button
        }
    }

    private func shortcutKey(for index: Int) -> KeyEquivalent? {
        switch index {
        case 0: "0"
        case 1: "1"
        case 2: "2"
        case 3: "3"
        case 4: "4"
        case 5: "5"
        case 6: "6"
        case 7: "7"
        case 8: "8"
        default: nil
        }
    }
}
