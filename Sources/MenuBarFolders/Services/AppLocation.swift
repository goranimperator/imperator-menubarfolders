import Foundation

/// Where an app in a folder is now.
nonisolated enum AppLocation {
    /// The app where it was added from, or where macOS knows it to be when it has been moved since.
    /// Nil when it is gone, or only left in the Trash.
    static func find(_ app: URL, knownElsewhere: () -> URL?) -> URL? {
        if exists(app) { return app }
        guard let now = knownElsewhere(), exists(now),
              !now.pathComponents.contains(".Trash"), !now.pathComponents.contains(".Trashes") else { return nil }
        return now
    }

    private static func exists(_ app: URL) -> Bool {
        FileManager.default.fileExists(atPath: app.fileSystemPath)
    }
}
