import Foundation
import Observation

@Observable
final class Preferences {
    static let jiggleIntervals = [5, 10, 15, 30, 60, 120, 300]
    static let jiggleDistances = [1, 2, 5, 10, 20]
    private static let defaultJiggleInterval = 15
    private static let defaultJiggleDistance = 5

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

    var jiggleInterval: Int {
        didSet { defaults.set(jiggleInterval, forKey: Key.jiggleInterval) }
    }

    var jiggleDistance: Int {
        didSet { defaults.set(jiggleDistance, forKey: Key.jiggleDistance) }
    }

    var jiggleDuration: Duration {
        didSet {
            if let data = try? JSONEncoder().encode(jiggleDuration) {
                defaults.set(data, forKey: Key.jiggleDuration)
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.keepDisplayAwake: false,
            Key.launchAtLogin: true,
            Key.jiggleInterval: Self.defaultJiggleInterval,
            Key.jiggleDistance: Self.defaultJiggleDistance,
        ])
        self.keepDisplayAwake = defaults.bool(forKey: Key.keepDisplayAwake)
        self.launchAtLogin = defaults.bool(forKey: Key.launchAtLogin)
        self.lastUsedDuration = Self.loadLastUsedDuration(from: defaults) ?? .hours(1)
        let interval = defaults.integer(forKey: Key.jiggleInterval)
        let distance = defaults.integer(forKey: Key.jiggleDistance)
        self.jiggleInterval = Self.jiggleIntervals.contains(interval) ? interval : Self.defaultJiggleInterval
        self.jiggleDistance = Self.jiggleDistances.contains(distance) ? distance : Self.defaultJiggleDistance
        let duration = defaults.data(forKey: Key.jiggleDuration)
            .flatMap { try? JSONDecoder().decode(Duration.self, from: $0) }
        self.jiggleDuration = duration.flatMap { Duration.allPresets.contains($0) ? $0 : nil } ?? .hours(1)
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
        static let jiggleInterval = "jiggleInterval"
        static let jiggleDistance = "jiggleDistance"
        static let jiggleDuration = "jiggleDuration"
    }
}
