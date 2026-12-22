import AppKit

struct AppEntry: Identifiable, Codable, Hashable {
    let bundleIdentifier: String
    let name: String
    let path: String
    let isMenuBarApp: Bool
    var customName: String?

    var id: String { bundleIdentifier }
    var displayName: String {
        if let custom = customName, !custom.isEmpty { return custom }
        return name
    }
    var url: URL { URL(filePath: path, directoryHint: .checkFileSystem) }
    private static var iconCache: [String: NSImage] = [:]

    /// The size an app's icon is kept at. The views draw it larger from the same image.
    nonisolated static let iconSize = NSSize(width: 32, height: 32)

    /// Cached after the first draw. An app that is not on disk gets the workspace's
    /// blank icon each time instead, so its own shows once its drive is back.
    var icon: NSImage {
        if let cached = Self.iconCache[path] { return cached }
        let img = NSWorkspace.shared.icon(forFile: path)
        img.size = Self.iconSize
        if FileManager.default.fileExists(atPath: path) { Self.iconCache[path] = img }
        return img
    }

    /// Keeps an icon already loaded elsewhere, the app picker's, for `path`.
    static func cacheIcon(_ image: NSImage, at path: String) {
        guard iconCache[path] == nil, let copy = image.copy() as? NSImage else { return }
        copy.size = iconSize
        iconCache[path] = copy
    }

    /// Drops the icon cached for `path`, so the next draw asks the workspace again.
    static func forgetIcon(at path: String) {
        iconCache[path] = nil
    }

    /// Loads the icons of `paths` off the main thread and keeps the ones not cached yet,
    /// so the first panel opened after launch does not ask the workspace for every icon on
    /// every page on main. An icon a draw needs before they arrive still loads on the spot.
    static func warmIcons(for paths: [String]) {
        let wanted = paths.filter { iconCache[$0] == nil }
        guard !wanted.isEmpty else { return }
        Task {
            let loaded = await loadIcons(wanted)
            for (path, image) in loaded where iconCache[path] == nil {
                iconCache[path] = image
            }
        }
    }

    @concurrent
    nonisolated private static func loadIcons(_ paths: [String]) async -> [String: NSImage] {
        var icons: [String: NSImage] = [:]
        for path in paths where FileManager.default.fileExists(atPath: path) {
            let image = NSWorkspace.shared.icon(forFile: path)
            image.size = iconSize
            icons[path] = image
        }
        return icons
    }

    enum CodingKeys: String, CodingKey {
        case bundleIdentifier, name, path, isMenuBarApp, customName
    }

    static func == (lhs: AppEntry, rhs: AppEntry) -> Bool {
        lhs.bundleIdentifier == rhs.bundleIdentifier
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(bundleIdentifier)
    }
}
