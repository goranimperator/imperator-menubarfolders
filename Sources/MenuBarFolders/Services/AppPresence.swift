import AppKit

/// Which apps of the folder on screen are missing from disk, checked off the main thread.
///
/// The settings grid used to ask `FileManager` for every app on every redraw, and a swipe
/// redraws on every pointer move: a stat per app per event on main, and a frozen window
/// while a network share or a sleeping disk answered. The check now runs in the background
/// when the folder's apps change, when the app comes to the front and when a drive mounts
/// or unmounts. Until it answers, an app counts as present, so opening a folder never
/// flashes "Missing".
@Observable
final class AppPresence {
    static let shared = AppPresence()

    private(set) var missing: Set<String> = []
    @ObservationIgnored private var paths: [String] = []
    @ObservationIgnored private var generation = 0
    /// Mount and unmount have no typed message (macOS 27.3), so they keep the
    /// name-based observer.
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    /// Stored: an observation ends when its token is released (brandbook 7.2).
    @ObservationIgnored private var activation: NotificationCenter.ObservationToken?

    private init() {
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification] {
            observers.append(workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.recheck() }
            })
        }
        activation = NotificationCenter.default.addObserver(of: NSApplication.self, for: .didBecomeActive) { [weak self] _ in
            self?.recheck()
        }
    }

    /// Checks `paths` in the background. A later check wins over one still running.
    func check(_ paths: [String]) async {
        self.paths = paths
        generation += 1
        let ticket = generation
        let found = await Self.missingPaths(among: paths)
        guard ticket == generation else { return }
        // An app that came back, on a drive that mounted, gets its own icon again
        // instead of the blank one cached while it was gone.
        for path in missing.subtracting(found) { AppEntry.forgetIcon(at: path) }
        if found != missing { missing = found }
    }

    private func recheck() {
        guard !paths.isEmpty else { return }
        let paths = self.paths
        Task { await check(paths) }
    }

    @concurrent
    nonisolated private static func missingPaths(among paths: [String]) async -> Set<String> {
        return Set(paths.filter { !FileManager.default.fileExists(atPath: $0) })
    }
}
