import Foundation
import Testing
@testable import Cortado

@MainActor
@Suite struct JiggleControllerTests {
    @Test func nudgesWithinDisplayAndRestoresCursor() {
        let (controller, input, time, prefs) = fixture()
        defer { controller.stop() }
        prefs.jiggleInterval = 5
        prefs.jiggleDistance = 10
        input.cursor = CGPoint(x: 98, y: 50)
        controller.start(prefs: prefs)

        time.elapsed = 2
        controller.tick()
        #expect(input.moves.isEmpty)

        time.elapsed = 3
        controller.tick()
        #expect(input.moves == [CGPoint(x: 88, y: 50)])
        time.elapsed = 3.12
        input.idleSeconds = 0.11
        controller.finishMove()
        #expect(input.moves == [CGPoint(x: 88, y: 50), CGPoint(x: 98, y: 50)])

        input.idleSeconds = 10
        time.elapsed = 7
        controller.tick()
        #expect(input.moves.count == 2)
        time.elapsed = 8
        controller.tick()
        #expect(input.moves.count == 3)
    }

    @Test func waitsForIdleAndUnlockAndExpiresWhileLocked() {
        let (controller, input, time, prefs) = fixture()
        defer { controller.stop() }
        prefs.jiggleInterval = 5
        prefs.jiggleDuration = .minutes(10)
        controller.start(prefs: prefs)

        time.elapsed = 5
        input.idleSeconds = 1
        controller.tick()
        #expect(controller.status == .activity)

        input.idleSeconds = nil
        controller.tick()
        #expect(controller.status == .activity)

        input.idleSeconds = 9
        input.sessionIsUnlocked = false
        controller.tick()
        #expect(controller.status == .locked)
        #expect(input.moves.isEmpty)

        input.sessionIsUnlocked = true
        controller.tick()
        #expect(input.moves.count == 1)

        input.sessionIsUnlocked = false
        time.elapsed = 600
        controller.tick()
        #expect(controller.status == .stopped)
        #expect(input.moves.count == 1)
    }

    @Test func waitsForAccessibilityAndPausesAfterRevocation() {
        let (controller, input, time, prefs) = fixture()
        defer { controller.stop() }
        prefs.jiggleDuration = .minutes(10)
        input.hasAccess = false
        controller.start(prefs: prefs)
        time.elapsed = 700
        controller.tick()
        #expect(controller.status == .permission)
        #expect(input.moves.isEmpty)

        input.hasAccess = true
        controller.tick()
        #expect(controller.status == .running)
        #expect(input.moves.isEmpty)

        time.elapsed = 703
        input.hasAccess = false
        controller.tick()
        #expect(controller.status == .permission)
        #expect(input.moves.isEmpty)

        input.hasAccess = true
        controller.tick()
        #expect(input.moves.count == 1)
    }

    @Test(arguments: [false, true])
    func stopsWithoutRestoringAfterNewInput(nonMoveInput: Bool) {
        let (controller, input, time, prefs) = fixture()
        controller.start(prefs: prefs)
        time.elapsed = 30
        controller.tick()
        time.elapsed = 30.12
        input.idleSeconds = nonMoveInput ? 0.11 : 0.02
        input.nonMoveInput = nonMoveInput
        controller.stop()
        #expect(controller.status == .stopped)
        #expect(input.moves.count == 1)
    }

    private func fixture() -> (JiggleController, TestInput, TestClock, Preferences) {
        let input = TestInput()
        let time = TestClock()
        let defaults = UserDefaults(suiteName: "cortado.tests.\(UUID().uuidString)")!
        let controller = JiggleController(input: input, clock: time, uptime: { time.elapsed })
        return (controller, input, time, Preferences(defaults: defaults))
    }
}

private final class TestClock: ClockProviding {
    var elapsed: TimeInterval = 0
    var now: Date { Date(timeIntervalSinceReferenceDate: elapsed) }
}

private final class TestInput: JiggleInput {
    var hasAccess = true
    var sessionIsUnlocked = true
    var idleSeconds: TimeInterval? = 10
    var mouseButtonIsDown = false
    var nonMoveInput = false
    var cursor: CGPoint? = CGPoint(x: 50, y: 50)
    var moves: [CGPoint] = []

    func hadNonMoveInput(within seconds: TimeInterval) -> Bool { nonMoveInput }

    func bounds(at point: CGPoint) -> CGRect? { CGRect(x: 0, y: 0, width: 100, height: 100) }

    func move(to point: CGPoint) -> Bool {
        moves.append(point)
        cursor = point
        return true
    }
}
