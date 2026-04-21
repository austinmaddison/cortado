import Foundation
import Observation

@Observable
final class Preferences {
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.activateOnLeftClick: false,
            Key.keepDisplayAwake: false,
            Key.launchAtLogin: true,
        ])
    }

    var activateOnLeftClick: Bool {
        get { defaults.bool(forKey: Key.activateOnLeftClick) }
        set { defaults.set(newValue, forKey: Key.activateOnLeftClick) }
    }

    var keepDisplayAwake: Bool {
        get { defaults.bool(forKey: Key.keepDisplayAwake) }
        set { defaults.set(newValue, forKey: Key.keepDisplayAwake) }
    }

    var launchAtLogin: Bool {
        get { defaults.bool(forKey: Key.launchAtLogin) }
        set { defaults.set(newValue, forKey: Key.launchAtLogin) }
    }

    var lastUsedDuration: Duration {
        get {
            guard let data = defaults.data(forKey: Key.lastUsedDuration),
                  let d = try? JSONDecoder().decode(Duration.self, from: data)
            else { return .hours(1) }
            return d
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            defaults.set(data, forKey: Key.lastUsedDuration)
        }
    }

    func rememberLastUsed(_ duration: Duration) {
        if case .indefinite = duration { return }
        lastUsedDuration = duration
    }

    private enum Key {
        static let activateOnLeftClick = "activateOnLeftClick"
        static let keepDisplayAwake = "keepDisplayAwake"
        static let launchAtLogin = "launchAtLogin"
        static let lastUsedDuration = "lastUsedDuration"
    }
}
