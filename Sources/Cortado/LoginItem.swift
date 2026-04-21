import Foundation
import ServiceManagement
import os

@MainActor
enum LoginItem {
    private static let log = Logger(subsystem: "com.moghtaderi.cortado", category: "LoginItem")

    static var isRegistered: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> Bool {
        let service = SMAppService.mainApp
        do {
            switch (service.status, enabled) {
            case (.enabled, true), (.notRegistered, false), (.notFound, false):
                return enabled
            case (_, true):
                try service.register()
            case (_, false):
                try service.unregister()
            }
        } catch {
            log.error("Failed to change launch-at-login: \(error.localizedDescription, privacy: .public)")
            return service.status == .enabled
        }
        return enabled
    }
}
