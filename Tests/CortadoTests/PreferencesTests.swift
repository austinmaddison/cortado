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
        #expect(prefs.activateOnLeftClick == false)
        #expect(prefs.keepDisplayAwake == false)
        #expect(prefs.launchAtLogin == true)
        #expect(prefs.lastUsedDuration == .hours(1))
    }

    @Test func valuesPersist() {
        let ud = makeDefaults()
        do {
            let p = Preferences(defaults: ud)
            p.activateOnLeftClick = true
            p.keepDisplayAwake = true
            p.launchAtLogin = false
            p.lastUsedDuration = .hours(4)
        }
        let reloaded = Preferences(defaults: ud)
        #expect(reloaded.activateOnLeftClick == true)
        #expect(reloaded.keepDisplayAwake == true)
        #expect(reloaded.launchAtLogin == false)
        #expect(reloaded.lastUsedDuration == .hours(4))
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
