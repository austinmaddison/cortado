import Foundation
import IOKit.pwr_mgt
import Observation

enum AssertionKind: Equatable {
    case preventIdleSystemSleep
    case preventIdleDisplaySleep

    var iokitType: String {
        switch self {
        case .preventIdleSystemSleep: kIOPMAssertPreventUserIdleSystemSleep
        case .preventIdleDisplaySleep: kIOPMAssertPreventUserIdleDisplaySleep
        }
    }

    var humanName: String {
        switch self {
        case .preventIdleSystemSleep: "Cortado — keeping system awake"
        case .preventIdleDisplaySleep: "Cortado — keeping display awake"
        }
    }
}

protocol WakeAsserting: AnyObject {
    func createAssertion(kind: AssertionKind) -> UInt32?
    func releaseAssertion(id: UInt32)
}

final class IOKitWakeAsserter: WakeAsserting {
    func createAssertion(kind: AssertionKind) -> UInt32? {
        var assertionID: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(
            kind.iokitType as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            kind.humanName as CFString,
            &assertionID
        )
        return result == kIOReturnSuccess ? UInt32(assertionID) : nil
    }

    func releaseAssertion(id: UInt32) {
        IOPMAssertionRelease(IOPMAssertionID(id))
    }
}

@MainActor
protocol WakeControlling: AnyObject {
    var isActive: Bool { get }
    var displayAwake: Bool { get }
    func start(keepDisplayAwake: Bool)
    func stop()
    func setKeepDisplayAwake(_ keep: Bool)
}

@MainActor
@Observable
final class WakeController: WakeControlling {
    @ObservationIgnored private let asserter: WakeAsserting
    @ObservationIgnored private var systemAssertionID: UInt32?
    @ObservationIgnored private var displayAssertionID: UInt32?

    var isActive: Bool { systemAssertionID != nil }
    var displayAwake: Bool { displayAssertionID != nil }

    init(asserter: WakeAsserting = IOKitWakeAsserter()) {
        self.asserter = asserter
    }

    func start(keepDisplayAwake: Bool) {
        guard !isActive else { return }
        guard let sysID = asserter.createAssertion(kind: .preventIdleSystemSleep) else {
            return
        }
        systemAssertionID = sysID
        setKeepDisplayAwake(keepDisplayAwake)
    }

    /// Add or remove the display-sleep assertion while a session is active.
    /// Safe to call when inactive — becomes a no-op.
    func setKeepDisplayAwake(_ keep: Bool) {
        guard isActive else { return }
        switch (keep, displayAssertionID) {
        case (true, nil):
            displayAssertionID = asserter.createAssertion(kind: .preventIdleDisplaySleep)
        case (false, .some(let id)):
            asserter.releaseAssertion(id: id)
            displayAssertionID = nil
        default:
            break
        }
    }

    func stop() {
        guard isActive else { return }
        if let id = systemAssertionID { asserter.releaseAssertion(id: id) }
        if let id = displayAssertionID { asserter.releaseAssertion(id: id) }
        systemAssertionID = nil
        displayAssertionID = nil
    }
}
