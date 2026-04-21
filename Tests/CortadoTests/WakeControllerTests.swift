import Testing
@testable import Cortado

@MainActor
@Suite struct WakeControllerTests {
    final class FakeAsserter: WakeAsserting {
        var activeAssertions: [AssertionKind] = []
        var nextID: UInt32 = 1
        var liveIDs: Set<UInt32> = []
        var liveKindsByID: [UInt32: AssertionKind] = [:]

        func createAssertion(kind: AssertionKind) -> UInt32? {
            let id = nextID
            nextID += 1
            liveIDs.insert(id)
            liveKindsByID[id] = kind
            activeAssertions.append(kind)
            return id
        }

        func releaseAssertion(id: UInt32) {
            liveIDs.remove(id)
            liveKindsByID.removeValue(forKey: id)
        }

        var liveKinds: Set<AssertionKind> { Set(liveKindsByID.values) }
    }

    @Test func startCreatesSystemAssertionOnly() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: false)
        #expect(c.isActive == true)
        #expect(c.displayAwake == false)
        #expect(fake.liveKinds == [.preventIdleSystemSleep])
    }

    @Test func startWithDisplayCreatesBothAssertions() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: true)
        #expect(c.isActive == true)
        #expect(c.displayAwake == true)
        #expect(fake.liveKinds == [.preventIdleSystemSleep, .preventIdleDisplaySleep])
    }

    @Test func doubleStartIsIdempotent() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: false)
        c.start(keepDisplayAwake: false)
        #expect(fake.liveIDs.count == 1)
    }

    @Test func stopReleasesAllAssertions() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: true)
        c.stop()
        #expect(c.isActive == false)
        #expect(c.displayAwake == false)
        #expect(fake.liveIDs.isEmpty)
    }

    @Test func stopWithoutStartIsNoop() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.stop()
        #expect(c.isActive == false)
        #expect(fake.liveIDs.isEmpty)
    }

    @Test func toggleDisplayOnDuringSession() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: false)
        #expect(c.displayAwake == false)
        c.setKeepDisplayAwake(true)
        #expect(c.displayAwake == true)
        #expect(fake.liveKinds == [.preventIdleSystemSleep, .preventIdleDisplaySleep])
    }

    @Test func toggleDisplayOffDuringSession() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: true)
        c.setKeepDisplayAwake(false)
        #expect(c.displayAwake == false)
        #expect(fake.liveKinds == [.preventIdleSystemSleep])
    }

    @Test func toggleDisplayWhenInactiveIsNoop() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.setKeepDisplayAwake(true)
        #expect(c.displayAwake == false)
        #expect(fake.liveIDs.isEmpty)
    }

    @Test func redundantToggleDoesNotLeakAssertions() {
        let fake = FakeAsserter()
        let c = WakeController(asserter: fake)
        c.start(keepDisplayAwake: true)
        c.setKeepDisplayAwake(true)    // redundant on
        c.setKeepDisplayAwake(true)    // redundant on
        #expect(fake.liveKinds == [.preventIdleSystemSleep, .preventIdleDisplaySleep])
        #expect(fake.liveIDs.count == 2)
    }
}

@MainActor
@Suite struct WakeControllerRealIOKitTests {
    @Test func realIOKitAsserterHandlesBothKinds() {
        let asserter = IOKitWakeAsserter()
        guard let sys = asserter.createAssertion(kind: .preventIdleSystemSleep),
              let dsp = asserter.createAssertion(kind: .preventIdleDisplaySleep) else {
            Issue.record("IOKit refused to create one of the assertions")
            return
        }
        asserter.releaseAssertion(id: sys)
        asserter.releaseAssertion(id: dsp)
    }
}
