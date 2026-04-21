import Foundation

enum Duration: Equatable, Hashable, Codable {
    case indefinite
    case minutes(Int)
    case hours(Int)

    static let allPresets: [Duration] = [
        .indefinite,
        .minutes(10), .minutes(30),
        .hours(1), .hours(2), .hours(4),
        .hours(8), .hours(12), .hours(24),
    ]

    var seconds: TimeInterval? {
        switch self {
        case .indefinite: nil
        case .minutes(let m): TimeInterval(m) * 60
        case .hours(let h): TimeInterval(h) * 3600
        }
    }

    var menuLabel: String {
        switch self {
        case .indefinite: "Until I turn it off"
        case .minutes(let m): "\(m) minutes"
        case .hours(1): "1 hour"
        case .hours(let h): "\(h) hours"
        }
    }

    static func formatShort(remainingSeconds: Int) -> String {
        let totalMinutes = max(1, Int((Double(remainingSeconds) / 60.0).rounded(.up)))
        if totalMinutes < 60 {
            return "\(totalMinutes)m"
        }
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return minutes == 0 ? "\(hours)h" : "\(hours)h \(minutes)m"
    }
}
