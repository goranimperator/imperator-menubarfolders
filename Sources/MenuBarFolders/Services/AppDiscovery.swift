import AppKit

nonisolated struct DiscoveredApp: Identifiable {
    let url: URL
    let name: String
    let bundleIdentifier: String
    let isMenuBarApp: Bool
    let icon: NSImage

    var id: String { bundleIdentifier }
}

/// The app picker's list. `nonisolated`, because the search runs off the main actor: nothing here
/// touches NSApp, a window or a view, and `NSWorkspace.icon(forFile:)` and `Bundle` are the only
/// AppKit calls.
nonisolated enum AppDiscovery {
    /// `installedApps()` off the main thread. Awaited straight from a view's `.task`
    /// rather than wrapped in a detached task, so closing the picker cancels the search:
    /// a detached task does not inherit the cancellation.
    @concurrent
    static func scanInstalledApps() async -> [DiscoveredApp] {
        return installedApps()
    }

    private static func installedApps() -> [DiscoveredApp] {
        var seen = Set<String>()
        var apps: [DiscoveredApp] = []
        for url in AppScan.apps(on: VolumeScanSettings().volumesToScan()) {
            if Task.isCancelled { return [] }
            guard let app = discoveredApp(at: url), seen.insert(app.bundleIdentifier).inserted else { continue }
            apps.append(app)
        }
        return apps.sorted(by: inOrder)
    }

    /// Menu bar apps first, each half by name.
    static func inOrder(_ lhs: DiscoveredApp, _ rhs: DiscoveredApp) -> Bool {
        if lhs.isMenuBarApp != rhs.isMenuBarApp { return lhs.isMenuBarApp }
        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }

    /// The found apps with those chosen in the file dialog among them. A folder keeps an app by its
    /// bundle id, so two copies of one app are one row, and the file the user pointed at is the one
    /// that stays.
    @MainActor static func adding(_ chosen: [DiscoveredApp], to found: [DiscoveredApp]) -> [DiscoveredApp] {
        chosen.merging(found, identity: \.id, by: inOrder)
    }

    /// Reads one `.app` bundle. Also the path the file dialog takes, so an app chosen by
    /// hand is built exactly like a scanned one.
    static func discoveredApp(at url: URL) -> DiscoveredApp? {
        // Resolve symlinks for correct icons (brand book §22.2)
        let resolved = url.resolvingSymlinksInPath()
        guard let bundle = Bundle(url: resolved),
              let bundleID = bundle.bundleIdentifier else { return nil }

        let icon = NSWorkspace.shared.icon(forFile: resolved.fileSystemPath)
        icon.size = AppEntry.iconSize

        return DiscoveredApp(
            url: url,
            name: AppScan.appName(at: url),
            bundleIdentifier: bundleID,
            isMenuBarApp: isMenuBarApp(bundle: bundle),
            icon: icon
        )
    }

    private static func isMenuBarApp(bundle: Bundle) -> Bool {
        guard let info = bundle.infoDictionary else { return false }
        if let val = info["LSUIElement"] as? Bool { return val }
        if let val = info["LSUIElement"] as? String { return val == "1" || val.uppercased() == "YES" || val.uppercased() == "TRUE" }
        if let val = info["LSUIElement"] as? Int { return val == 1 }
        return false
    }

    static func toAppEntry(_ app: DiscoveredApp) -> AppEntry {
        AppEntry(
            bundleIdentifier: app.bundleIdentifier,
            name: app.name,
            path: app.url.fileSystemPath,
            isMenuBarApp: app.isMenuBarApp
        )
    }
}
