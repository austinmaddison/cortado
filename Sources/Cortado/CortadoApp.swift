import SwiftUI
import AppKit

@main
@MainActor
struct CortadoApp: App {
    @State private var prefs: Preferences
    @State private var wake: WakeController
    @State private var timer: TimerModel
    @State private var jiggler = JiggleController()

    init() {
        let prefs = Preferences()
        let wake = WakeController()
        _prefs = State(initialValue: prefs)
        _wake = State(initialValue: wake)
        _timer = State(initialValue: TimerModel(wake: wake))

        LoginItem.setEnabled(prefs.launchAtLogin)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(
                timer: timer,
                prefs: prefs,
                jiggler: jiggler,
                onDurationSelected: handleDuration,
                onStop: { timer.stop() },
                onKeepDisplayAwakeChanged: { wake.setKeepDisplayAwake($0) },
                onLaunchAtLoginChanged: { LoginItem.setEnabled($0) }
            )
        } label: {
            MenuBarLabel(
                isActive: timer.isActive,
                remainingSeconds: timer.remainingSeconds,
                isIndefinite: timer.isActive && timer.activeDuration == .indefinite,
                jiggleStatus: jiggler.status
            )
        }
        .menuBarExtraStyle(.menu)
    }

    private func handleDuration(_ duration: Duration) {
        prefs.rememberLastUsed(duration)
        timer.start(duration: duration, keepDisplayAwake: prefs.keepDisplayAwake)
    }
}
