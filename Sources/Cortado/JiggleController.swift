import Foundation
import Observation

@MainActor
protocol JiggleInput {
    var hasAccess: Bool { get }
    var sessionIsUnlocked: Bool { get }
    var idleSeconds: TimeInterval? { get }
    var mouseButtonIsDown: Bool { get }
    var cursor: CGPoint? { get }

    func hadNonMoveInput(within seconds: TimeInterval) -> Bool
    func bounds(at point: CGPoint) -> CGRect?
    func move(to point: CGPoint) -> Bool
}

@MainActor
@Observable
final class JiggleController {
    enum Status: String {
        case stopped
        case running
        case activity = "Paused for user activity"
        case locked = "Paused while screen is locked"
        case permission = "Paused until Accessibility is granted"
    }

    private(set) var status: Status = .stopped
    var isActive: Bool { status != .stopped }

    @ObservationIgnored private let input: JiggleInput
    @ObservationIgnored private let clock: ClockProviding
    @ObservationIgnored private let uptime: () -> TimeInterval
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var returnTask: Task<Void, Never>?
    @ObservationIgnored private var pendingMove: (origin: CGPoint, target: CGPoint, beganAt: TimeInterval)?
    @ObservationIgnored private var startedAt: Date?
    @ObservationIgnored private var sessionSeconds: TimeInterval?
    @ObservationIgnored private var nextMove: TimeInterval = 0
    @ObservationIgnored private var interval: TimeInterval = 0
    @ObservationIgnored private var distance: CGFloat = 0

    init(input: JiggleInput = MouseJiggleInput(), clock: ClockProviding = SystemClock(),
         uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.input = input
        self.clock = clock
        self.uptime = uptime
    }

    func start(prefs: Preferences) {
        guard !isActive else { return }
        startedAt = nil
        sessionSeconds = prefs.jiggleDuration.seconds
        interval = TimeInterval(prefs.jiggleInterval)
        distance = CGFloat(prefs.jiggleDistance)
        status = .running
        tick()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            MainActor.assumeIsolated { self.tick() }
        }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        finishMove()
        timer?.invalidate()
        timer = nil
        status = .stopped
    }

    func tick() {
        guard isActive else { return }
        let now = clock.now
        if let startedAt, let sessionSeconds, now.timeIntervalSince(startedAt) >= sessionSeconds {
            stop()
            return
        }

        guard input.hasAccess else {
            status = .permission
            return
        }
        guard input.sessionIsUnlocked else {
            status = .locked
            return
        }
        if startedAt == nil {
            startedAt = now
            nextMove = uptime() + 3
        }
        // A posted movement resets HIDIdleTime. The minimum interval exceeds
        // the idle threshold, so the next due check measures subsequent input.
        guard uptime() >= nextMove, pendingMove == nil else {
            status = .running
            return
        }
        guard let idle = input.idleSeconds, idle >= 3, !input.mouseButtonIsDown else {
            status = .activity
            return
        }

        status = .running
        guard let origin = input.cursor, let bounds = input.bounds(at: origin) else { return }
        let right = origin.x + distance
        let target = CGPoint(x: right < bounds.maxX ? right : max(bounds.minX, origin.x - distance),
                             y: origin.y)
        guard target != origin else { return }

        let beganAt = uptime()
        guard input.move(to: target) else { return }
        nextMove = beganAt + interval
        pendingMove = (origin, target, beganAt)
        returnTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            self?.finishMove()
        }
    }

    func finishMove() {
        returnTask?.cancel()
        returnTask = nil
        guard let move = pendingMove else { return }
        pendingMove = nil
        let elapsed = uptime() - move.beganAt
        // A fresh check also protects the delayed return when stopping or locking.
        // Allow for delivery of our own event to WindowServer after posting it.
        guard input.sessionIsUnlocked, input.hasAccess, !input.mouseButtonIsDown,
              let idle = input.idleSeconds, idle >= elapsed - 0.025,
              !input.hadNonMoveInput(within: elapsed),
              input.cursor == move.target else { return }
        _ = input.move(to: move.origin)
    }
}
