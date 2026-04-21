import SwiftUI
import AppKit

struct MenuContent: View {
    @Bindable var timer: TimerModel
    @Bindable var prefs: Preferences
    let onDurationSelected: (Duration) -> Void
    let onStop: () -> Void
    let onLaunchAtLoginChanged: (Bool) -> Void

    var body: some View {
        Text(headerText)
            .font(.system(size: 12, weight: .medium))

        if prefs.activateOnLeftClick && !timer.isActive {
            Divider()
            Button("⚡ Start now — \(prefs.lastUsedDuration.menuLabel)") {
                onDurationSelected(prefs.lastUsedDuration)
            }
            .keyboardShortcut(.return, modifiers: .command)
        }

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

        Toggle("Activate on left-click", isOn: $prefs.activateOnLeftClick)
        Toggle("Keep display awake too", isOn: $prefs.keepDisplayAwake)
        Toggle("Launch at login", isOn: Binding(
            get: { prefs.launchAtLogin },
            set: { newValue in
                prefs.launchAtLogin = newValue
                onLaunchAtLoginChanged(newValue)
            }
        ))

        Divider()

        Button("Quit Cortado") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q", modifiers: .command)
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
