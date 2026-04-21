import Foundation
import IOKit.pwr_mgt
import Observation

enum AssertionKind: Equatable {
    case preventIdleSystemSleep
    case noDisplaySleep

    var iokitType: String {
        switch self {
        case .preventIdleSystemSleep: kIOPMAssertPreventUserIdleSystemSleep
        case .noDisplaySleep: kIOPMAssertionTypeNoDisplaySleep
        }
    }

    var humanName: String {
        switch self {
        case .preventIdleSystemSleep: "Cortado — keeping system awake"
        case .noDisplaySleep: "Cortado — keeping display awake"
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
    func start(keepDisplayAwake: Bool)
    func stop()
}

@MainActor
@Observable
final class WakeController: WakeControlling {
    @ObservationIgnored private let asserter: WakeAsserting
    @ObservationIgnored private var liveIDs: [UInt32] = []

    private(set) var isActive: Bool = false

    init(asserter: WakeAsserting = IOKitWakeAsserter()) {
        self.asserter = asserter
    }

    func start(keepDisplayAwake: Bool) {
        guard !isActive else { return }
        var created: [UInt32] = []
        if let id = asserter.createAssertion(kind: .preventIdleSystemSleep) {
            created.append(id)
        } else {
            return
        }
        if keepDisplayAwake {
            if let id = asserter.createAssertion(kind: .noDisplaySleep) {
                created.append(id)
            } else {
                asserter.releaseAssertion(id: created[0])
                return
            }
        }
        liveIDs = created
        isActive = true
    }

    func stop() {
        guard isActive else { return }
        for id in liveIDs { asserter.releaseAssertion(id: id) }
        liveIDs.removeAll()
        isActive = false
    }
}
