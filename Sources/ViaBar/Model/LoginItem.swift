import AppKit
import ServiceManagement

/// "Open at Login", via the system's login items (SMAppService).
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    /// Set from the menu: shows a problem, or the settings page where macOS wants approval.
    @MainActor
    static func setFromUI(_ enabled: Bool) {
        if let error = set(enabled) {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "Couldn't change Open at Login"
            alert.informativeText = error
            alert.runModal()
        } else if enabled, SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    /// Returns an error message, or nil on success.
    @discardableResult
    static func set(_ enabled: Bool) -> String? {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return nil
        } catch {
            NSLog("[ViaBar] open at login: %@", error.localizedDescription)
            return error.localizedDescription
        }
    }
}
