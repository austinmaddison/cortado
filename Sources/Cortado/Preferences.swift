import Foundation
import Observation

@Observable
final class Preferences {
    @ObservationIgnored private let defaults: UserDefaults

    var keepDisplayAwake: Bool {
        didSet { defaults.set(keepDisplayAwake, forKey: Key.keepDisplayAwake) }
    }

    var launchAtLogin: Bool {
        didSet { defaults.set(launchAtLogin, forKey: Key.launchAtLogin) }
    }

    var lastUsedDuration: Duration {
        didSet {
            if let data = try? JSONEncoder().encode(lastUsedDuration) {
                defaults.set(data, forKey: Key.lastUsedDuration)
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.keepDisplayAwake: false,
            Key.launchAtLogin: true,
        ])
        self.keepDisplayAwake = defaults.bool(forKey: Key.keepDisplayAwake)
        self.launchAtLogin = defaults.bool(forKey: Key.launchAtLogin)
        self.lastUsedDuration = Self.loadLastUsedDuration(from: defaults) ?? .hours(1)
    }

    func rememberLastUsed(_ duration: Duration) {
        if case .indefinite = duration { return }
        lastUsedDuration = duration
    }

    private static func loadLastUsedDuration(from defaults: UserDefaults) -> Duration? {
        guard let data = defaults.data(forKey: Key.lastUsedDuration) else { return nil }
        return try? JSONDecoder().decode(Duration.self, from: data)
    }

    private enum Key {
        static let keepDisplayAwake = "keepDisplayAwake"
        static let launchAtLogin = "launchAtLogin"
        static let lastUsedDuration = "lastUsedDuration"
    }
}
