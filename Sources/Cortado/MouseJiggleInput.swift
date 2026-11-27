import AppKit
import CoreGraphics
import IOKit

// Mouse event posting and HID idle sampling adapted from AlwaysJiggle's
// helpers/jiggle-helper.swift. See THIRD-PARTY-NOTICES.
@MainActor
struct MouseJiggleInput: JiggleInput {
    var hasAccess: Bool { CGPreflightPostEventAccess() }

    var sessionIsUnlocked: Bool {
        guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return session[kCGSessionOnConsoleKey] as? Bool == true
            && session[kCGSessionLoginDoneKey] as? Bool == true
            && session["CGSSessionScreenIsLocked"] as? Bool != true
    }

    var idleSeconds: TimeInterval? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != IO_OBJECT_NULL else { return nil }
        defer { IOObjectRelease(service) }
        guard let idle = IORegistryEntryCreateCFProperty(
            service, "HIDIdleTime" as CFString, kCFAllocatorDefault, 0
        )?.takeRetainedValue() as? NSNumber else { return nil }
        return idle.doubleValue / 1_000_000_000
    }

    var mouseButtonIsDown: Bool { NSEvent.pressedMouseButtons != 0 }
    var cursor: CGPoint? { CGEvent(source: nil)?.location }

    func hadNonMoveInput(within seconds: TimeInterval) -> Bool {
        let eventTypes: [CGEventType] = [
            .keyDown, .keyUp, .flagsChanged, .scrollWheel,
            .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp,
            .otherMouseDown, .otherMouseUp, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
        ]
        return eventTypes.contains {
            CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: $0) < seconds
        }
    }

    func bounds(at point: CGPoint) -> CGRect? {
        var display: CGDirectDisplayID = 0
        var count: UInt32 = 0
        guard CGGetDisplaysWithPoint(point, 1, &display, &count) == .success,
              count > 0, CGDisplayIsAsleep(display) == 0 else { return nil }
        return CGDisplayBounds(display)
    }

    func move(to point: CGPoint) -> Bool {
        guard let source = CGEventSource(stateID: .hidSystemState),
              let event = CGEvent(mouseEventSource: source, mouseType: .mouseMoved,
                                  mouseCursorPosition: point, mouseButton: .left) else { return false }
        // Keep real input flowing during and immediately after a synthetic move.
        source.localEventsSuppressionInterval = 0
        event.post(tap: .cghidEventTap)
        return true
    }
}
