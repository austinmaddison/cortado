import Foundation
import Observation

protocol ClockProviding: AnyObject {
    var now: Date { get }
}

final class SystemClock: ClockProviding {
    var now: Date { Date() }
}

@MainActor
@Observable
final class TimerModel {
    @ObservationIgnored private let wake: WakeControlling
    @ObservationIgnored private let clock: ClockProviding
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var endDate: Date?

    private(set) var isActive: Bool = false
    private(set) var activeDuration: Duration?
    private(set) var remainingSeconds: Int?

    init(wake: WakeControlling, clock: ClockProviding = SystemClock()) {
        self.wake = wake
        self.clock = clock
    }

    func start(duration: Duration, keepDisplayAwake: Bool) {
        if isActive { stopInternal() }
        wake.start(keepDisplayAwake: keepDisplayAwake)
        guard wake.isActive else { return }

        activeDuration = duration
        isActive = true

        if let seconds = duration.seconds {
            endDate = clock.now.addingTimeInterval(seconds)
            remainingSeconds = Int(seconds)
            startTicking()
        } else {
            endDate = nil
            remainingSeconds = nil
        }
    }

    func stop() { stopInternal() }

    func tickForTesting() { tick() }

    private func startTicking() {
        timer?.invalidate()
        let t = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isActive, let end = endDate else { return }
        let remaining = Int(end.timeIntervalSince(clock.now).rounded(.down))
        if remaining <= 0 {
            stopInternal()
        } else {
            remainingSeconds = remaining
        }
    }

    private func stopInternal() {
        guard isActive else { return }
        timer?.invalidate()
        timer = nil
        endDate = nil
        remainingSeconds = nil
        activeDuration = nil
        isActive = false
        wake.stop()
    }
}
