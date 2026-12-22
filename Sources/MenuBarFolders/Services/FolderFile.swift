import Foundation

/// What reading folders.json found.
struct FolderFileResult {
    var folders: [MenuBarFolder] = []
    /// Set when something in the file could not be read. Shown once at launch.
    var problem: String?
    /// Where the unreadable file was kept, when it could be kept.
    var backupURL: URL?
    /// True when the file is unreadable AND could not be backed up. Saving would then overwrite
    /// the only copy, so the store does not save.
    var blocksSaving = false
}

/// Reads folders.json.
///
/// It used to read with `try?` twice and fall back to no folders, so one entry that did not
/// decode emptied the app, and the next change overwrote the file with that empty state and lost
/// every folder. Now each folder is decoded on its own, so one bad entry costs one folder rather
/// than all of them, and whenever anything could not be read the file is first copied aside, byte
/// for byte, before the store is ever allowed to write over it.
///
/// A file from a newer version is the other way to lose data. Every folder in it decodes, because
/// a key this version does not know is ignored, so nothing looks wrong at load. This version then
/// saves only the keys it knows, and the newer ones are gone. Such a file is copied aside too, once.
enum FolderFile {
    /// One array element decoded on its own. A failure becomes nil instead of failing the array.
    private struct Lossy<T: Decodable>: Decodable {
        let value: T?
        init(from decoder: Decoder) throws { value = try? T(from: decoder) }
    }

    static func load(from url: URL, now: Date = Date()) -> FolderFileResult {
        var result = FolderFileResult()
        guard FileManager.default.fileExists(atPath: url.fileSystemPath) else { return result }

        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            result.problem = "folders.json exists but could not be read (\(error.localizedDescription))."
            // Not readable, so not copyable either; the one thing left is not to write over it.
            result.blocksSaving = true
            return result
        }

        guard let elements = try? JSONDecoder().decode([Lossy<MenuBarFolder>].self, from: data) else {
            result.problem = "folders.json is not a list of folders."
            keepCopy(of: data, beside: url, prefix: "folders.unreadable-", now: now, into: &result)
            return result
        }

        result.folders = elements.compactMap(\.value).sorted { $0.order < $1.order }
        let lost = elements.count - result.folders.count
        if lost > 0 {
            result.problem = lost == 1
                ? "1 of \(elements.count) folders in folders.json could not be read and was left out."
                : "\(lost) of \(elements.count) folders in folders.json could not be read and were left out."
            keepCopy(of: data, beside: url, prefix: "folders.unreadable-", now: now, into: &result)
        } else if hasUnknownKeys(in: data) {
            // Nothing is lost at load, so there is nothing to tell the user. The copy is the
            // safety net for the save that would drop what this version does not know.
            keepCopy(of: data, beside: url, prefix: "folders.newer-", now: now, into: &result, blocksOnFailure: false)
        }
        return result
    }

    /// True when a folder or an app in the file has a key this version has no property for.
    /// The known keys come from the types themselves, so adding a property cannot leave this list
    /// behind and make every launch look like a newer file.
    private static func hasUnknownKeys(in data: Data) -> Bool {
        guard let raw = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return false }
        let folderKeys = knownKeys(of: MenuBarFolder(name: ""))
        let appKeys = knownKeys(of: AppEntry(bundleIdentifier: "", name: "", path: "", isMenuBarApp: false))
        for folder in raw {
            if !Set(folder.keys).isSubset(of: folderKeys) { return true }
            for app in (folder["apps"] as? [[String: Any]]) ?? [] where !Set(app.keys).isSubset(of: appKeys) {
                return true
            }
        }
        return false
    }

    private static func knownKeys<T>(of value: T) -> Set<String> {
        Set(Mirror(reflecting: value).children.compactMap(\.label))
    }

    /// How many copies of each kind stay. Every damaged file that differs leaves one, and nothing
    /// else takes them away.
    private static let copiesKept = 5

    /// Keeps a copy of `data` next to the file, unless an earlier copy of exactly these bytes is
    /// already there. The name carries the time so two different files cannot collide, which also
    /// meant a damaged file that was never saved gained a new copy on every launch.
    private static func keepCopy(
        of data: Data, beside url: URL, prefix: String, now: Date,
        into result: inout FolderFileResult, blocksOnFailure: Bool = true
    ) {
        let dir = url.deletingLastPathComponent()
        let existing = ((try? FileManager.default.contentsOfDirectory(atPath: dir.fileSystemPath)) ?? [])
            .filter { $0.hasPrefix(prefix) }
        if let same = existing.first(where: { (try? Data(contentsOf: dir.appending(path: $0, directoryHint: .checkFileSystem))) == data }) {
            result.backupURL = dir.appending(path: same, directoryHint: .checkFileSystem)
            return
        }

        let backup = dir.appending(path: "\(prefix)\(Int(now.timeIntervalSince1970)).json", directoryHint: .checkFileSystem)
        do {
            if FileManager.default.fileExists(atPath: backup.fileSystemPath) {
                try FileManager.default.removeItem(at: backup)
            }
            try FileManager.default.copyItem(at: url, to: backup)
            result.backupURL = backup
            // The oldest go, never the one just made. The name ends in the time it was made.
            let byAge = existing.sorted { age(of: $0, prefix) < age(of: $1, prefix) }
            for old in byAge.dropLast(copiesKept - 1) {
                try? FileManager.default.removeItem(at: dir.appending(path: old, directoryHint: .checkFileSystem))
            }
        } catch {
            guard blocksOnFailure else {
                NSLog("MenuBarFolders: could not keep a copy of folders.json: %@", "\(error)")
                return
            }
            result.blocksSaving = true
            result.problem = (result.problem ?? "") + " A copy could not be made (\(error.localizedDescription)), so changes will not be saved."
        }
    }

    private static func age(of name: String, _ prefix: String) -> Int {
        Int(name.dropFirst(prefix.count).prefix { $0.isNumber }) ?? 0
    }
}
