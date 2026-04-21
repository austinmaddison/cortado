import Testing
@testable import Cortado

@MainActor
@Suite struct WakeControllerTests {
    final class FakeAsserter: WakeAsserting {
        var activeAssertions: [AssertionKind] = []
        var nextID: UInt32 = 1
        var liveIDs: Set<UInt32> = []

        func createAssertion(kind: AssertionKind) -> UInt32? {
            let id = nextID
            nextID += 1
            liveIDs.insert(id)
            activeAssertions.append(kind)
            return id
        }

        func releaseAssertion(id: UInt32) {
            liveIDs.remove(id)
        }
    }

    @Test func startCreatesSystemAssertionOnly() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: false)
        #expect(c.isActive == true)
        #expect(fake.activeAssertions == [.preventIdleSystemSleep])
        #expect(fake.liveIDs.count == 1)
    }

    @Test func startWithDisplayCreatesBothAssertions() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: true)
        #expect(c.isActive == true)
        #expect(fake.activeAssertions == [.preventIdleSystemSleep, .noDisplaySleep])
        #expect(fake.liveIDs.count == 2)
    }

    @Test func doubleStartIsIdempotent() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: false)
        c.start(keepDisplayAwake: false)
        #expect(fake.activeAssertions.count == 1)
        #expect(fake.liveIDs.count == 1)
    }

    @Test func stopReleasesAllAssertions() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: true)
        c.stop()
        #expect(c.isActive == false)
        #expect(fake.liveIDs.isEmpty)
    }

    @Test func stopWithoutStartIsNoop() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.stop()
        #expect(c.isActive == false)
        #expect(fake.liveIDs.isEmpty)
    }

    @Test func restartAfterStopWithDisplayFlag() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: false)
        c.start(keepDisplayAwake: true)
        c.stop()
        c.start(keepDisplayAwake: true)
        #expect(fake.liveIDs.count == 2)
    }
}

@MainActor
@Suite struct WakeControllerRealIOKitTests {
    @Test func realIOKitAsserterCreatesAndReleases() {
        let asserter = IOKitWakeAsserter()
        guard let id = asserter.createAssertion(kind: .preventIdleSystemSleep) else {
            Issue.record("IOKit refused to create assertion on this system")
            return
        }
        asserter.releaseAssertion(id: id)
    }
}
