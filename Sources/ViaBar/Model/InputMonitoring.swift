import AppKit
import IOKit.hid

/// macOS's Input Monitoring permission. A keyboard's settings channel is part of
/// the keyboard itself, so macOS can block it until the user allows ViaBar.
enum InputMonitoring {
    static var isAllowed: Bool {
        #if SAMPLE_DATA
        if let forced = SampleData.inputMonitoringAllowed { return forced }
        #endif
        return IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted
    }

    /// Asks macOS (which also adds ViaBar to the list) and opens the settings page.
    @MainActor
    static func openSettings() {
        IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        let page = "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
        if let url = URL(string: page) { NSWorkspace.shared.open(url) }
    }

    /// The permission only takes effect in a newly started app.
    @MainActor
    static func relaunch() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; open \"$2\"",
                             "sh", String(ProcessInfo.processInfo.processIdentifier), Bundle.main.bundlePath]
        guard (try? process.run()) != nil else { return }
        NSApp.terminate(nil)
    }
}
