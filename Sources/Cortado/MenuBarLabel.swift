import SwiftUI

struct MenuBarLabel: View {
    let isActive: Bool
    let remainingSeconds: Int?
    let isIndefinite: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: isActive ? "cup.and.saucer.fill" : "cup.and.saucer")
            if let label = trailingLabel {
                Text(label)
                    .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
            }
        }
    }

    private var trailingLabel: String? {
        guard isActive else { return nil }
        if isIndefinite { return "∞" }
        guard let s = remainingSeconds else { return nil }
        return Duration.formatShort(remainingSeconds: s)
    }
}
