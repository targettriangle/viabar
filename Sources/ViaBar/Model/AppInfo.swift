import AppKit

/// Name and version, from Info.plist (the only place the version is written).
enum AppInfo {
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }

    @MainActor
    static func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        // One version is enough; hide the build number in parentheses.
        NSApp.orderFrontStandardAboutPanel(options: [.version: ""])
    }

    /// True the first time ViaBar runs on this Mac, when it opens its window:
    /// a menu bar app that shows nothing looks like it didn't start.
    static let isFirstRun: Bool = {
        let key = "hasLaunchedBefore"
        defer { UserDefaults.standard.set(true, forKey: key) }
        return !UserDefaults.standard.bool(forKey: key)
    }()
}
