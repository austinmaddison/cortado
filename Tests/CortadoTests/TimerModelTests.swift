import Testing
import Foundation
@testable import Cortado

@MainActor
@Suite struct TimerModelTests {
    final class FakeClock: ClockProviding {
        var now: Date = Date(timeIntervalSince1970: 1_000_000)
        func advance(by seconds: TimeInterval) { now = now.addingTimeInterval(seconds) }
    }

    final class FakeWake: WakeControlling {
        var isActive: Bool = false
        var displayAwake: Bool = false
        var startCount = 0
        var stopCount = 0
        var lastKeepDisplayAwake: Bool = false
        func start(keepDisplayAwake: Bool) {
            startCount += 1
            lastKeepDisplayAwake = keepDisplayAwake
            isActive = true
            displayAwake = keepDisplayAwake
        }
        func stop() {
            stopCount += 1
            isActive = false
            displayAwake = false
        }
        func setKeepDisplayAwake(_ keep: Bool) {
            guard isActive else { return }
            displayAwake = keep
        }
    }

    private func makeModel() -> (TimerModel, FakeClock, FakeWake) {
        let clock = FakeClock()
        let wake = FakeWake()
        let model = TimerModel(wake: wake, clock: clock)
        return (model, clock, wake)
    }

    @Test func startFiniteDurationActivatesWake() {
        let (model, _, wake) = makeModel()
        model.start(duration: .minutes(30), keepDisplayAwake: false)
        #expect(model.isActive == true)
        #expect(model.activeDuration == .minutes(30))
        #expect(wake.startCount == 1)
        #expect(wake.lastKeepDisplayAwake == false)
        #expect(model.remainingSeconds == 1800)
    }

    @Test func keepDisplayAwakeFlagForwarded() {
        let (model, _, wake) = makeModel()
        model.start(duration: .hours(1), keepDisplayAwake: true)
        #expect(wake.lastKeepDisplayAwake == true)
    }

    @Test func indefiniteHasNoRemaining() {
        let (model, _, _) = makeModel()
        model.start(duration: .indefinite, keepDisplayAwake: false)
        #expect(model.isActive == true)
        #expect(model.remainingSeconds == nil)
    }

    @Test func tickUpdatesRemaining() {
        let (model, clock, _) = makeModel()
        model.start(duration: .minutes(10), keepDisplayAwake: false)
        clock.advance(by: 60)
        model.tickForTesting()
        #expect(model.remainingSeconds == 540)
    }

    @Test func reachingZeroStops() {
        let (model, clock, wake) = makeModel()
        model.start(duration: .minutes(10), keepDisplayAwake: false)
        clock.advance(by: 600)
        model.tickForTesting()
        #expect(model.isActive == false)
        #expect(wake.stopCount == 1)
        #expect(model.remainingSeconds == nil)
    }

    @Test func stopIsIdempotent() {
        let (model, _, wake) = makeModel()
        model.stop()
        #expect(wake.stopCount == 0)
        model.start(duration: .minutes(10), keepDisplayAwake: false)
        model.stop()
        model.stop()
        #expect(wake.stopCount == 1)
    }

    @Test func startingWhileActiveReplacesSession() {
        let (model, _, wake) = makeModel()
        model.start(duration: .minutes(10), keepDisplayAwake: false)
        model.start(duration: .hours(2), keepDisplayAwake: true)
        #expect(model.activeDuration == .hours(2))
        #expect(model.remainingSeconds == 7200)
        #expect(wake.startCount == 2)
        #expect(wake.stopCount == 1)
        #expect(wake.lastKeepDisplayAwake == true)
    }

    @Test func remainingSecondsClampsAtZero() {
        let (model, clock, _) = makeModel()
        model.start(duration: .minutes(10), keepDisplayAwake: false)
        clock.advance(by: 10_000)
        model.tickForTesting()
        #expect(model.isActive == false)
        #expect(model.remainingSeconds == nil)
    }
}
