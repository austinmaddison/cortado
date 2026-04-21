import Foundation
import Testing
@testable import Cortado

@Suite struct DurationTests {
    @Test func secondsMapping() {
        #expect(Duration.minutes(10).seconds == 600)
        #expect(Duration.minutes(30).seconds == 1800)
        #expect(Duration.hours(1).seconds == 3600)
        #expect(Duration.hours(24).seconds == 86_400)
        #expect(Duration.indefinite.seconds == nil)
    }

    @Test func menuLabels() {
        #expect(Duration.indefinite.menuLabel == "Until I turn it off")
        #expect(Duration.minutes(10).menuLabel == "10 minutes")
        #expect(Duration.minutes(30).menuLabel == "30 minutes")
        #expect(Duration.hours(1).menuLabel == "1 hour")
        #expect(Duration.hours(2).menuLabel == "2 hours")
        #expect(Duration.hours(24).menuLabel == "24 hours")
    }

    @Test func shortLabelForRemainingSeconds() {
        #expect(Duration.formatShort(remainingSeconds: 45 * 60) == "45m")
        #expect(Duration.formatShort(remainingSeconds: 59) == "1m")
        #expect(Duration.formatShort(remainingSeconds: 60) == "1m")
        #expect(Duration.formatShort(remainingSeconds: 60 * 60) == "1h")
        #expect(Duration.formatShort(remainingSeconds: 2 * 60 * 60) == "2h")
        #expect(Duration.formatShort(remainingSeconds: 2 * 60 * 60 + 15 * 60) == "2h 15m")
        #expect(Duration.formatShort(remainingSeconds: 24 * 60 * 60) == "24h")
    }

    @Test func presetsAreComplete() {
        let expected: [Duration] = [
            .indefinite,
            .minutes(10), .minutes(30),
            .hours(1), .hours(2), .hours(4),
            .hours(8), .hours(12), .hours(24),
        ]
        #expect(Duration.allPresets == expected)
    }

    @Test func codableRoundTrip() throws {
        for d in Duration.allPresets {
            let data = try JSONEncoder().encode(d)
            let decoded = try JSONDecoder().decode(Duration.self, from: data)
            #expect(decoded == d)
        }
    }
}
