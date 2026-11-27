import Testing
import Foundation
@testable import Cortado

@Suite struct PreferencesTests {
    private func makeDefaults() -> UserDefaults {
        let suite = "com.moghtaderi.cortado.tests.\(UUID().uuidString)"
        let ud = UserDefaults(suiteName: suite)!
        ud.removePersistentDomain(forName: suite)
        return ud
    }

    @Test func defaultsMatchSpec() {
        let prefs = Preferences(defaults: makeDefaults())
        #expect(prefs.keepDisplayAwake == false)
        #expect(prefs.launchAtLogin == true)
        #expect(prefs.lastUsedDuration == .hours(1))
        #expect(prefs.jiggleInterval == 30)
        #expect(prefs.jiggleDistance == 2)
        #expect(prefs.jiggleDuration == .indefinite)
    }

    @Test func valuesPersist() {
        let ud = makeDefaults()
        do {
            let p = Preferences(defaults: ud)
            p.keepDisplayAwake = true
            p.launchAtLogin = false
            p.lastUsedDuration = .hours(4)
            p.jiggleInterval = 10
            p.jiggleDistance = 5
            p.jiggleDuration = .minutes(30)
        }
        let reloaded = Preferences(defaults: ud)
        #expect(reloaded.keepDisplayAwake == true)
        #expect(reloaded.launchAtLogin == false)
        #expect(reloaded.lastUsedDuration == .hours(4))
        #expect(reloaded.jiggleInterval == 10)
        #expect(reloaded.jiggleDistance == 5)
        #expect(reloaded.jiggleDuration == .minutes(30))
    }

    @Test func lastUsedDurationRejectsIndefinite() {
        let prefs = Preferences(defaults: makeDefaults())
        prefs.lastUsedDuration = .hours(2)
        prefs.rememberLastUsed(.indefinite)
        #expect(prefs.lastUsedDuration == .hours(2))
        prefs.rememberLastUsed(.hours(8))
        #expect(prefs.lastUsedDuration == .hours(8))
    }
}
