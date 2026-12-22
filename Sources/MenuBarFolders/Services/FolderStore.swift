import Foundation
import Observation
import SwiftUI

/// `@Observable` rather than `ObservableObject`: an `objectWillChange` send
/// re-renders every view observing the store, so hiding one folder redrew the whole
/// settings window. Observation tracks the properties a view actually read, which is
/// what keeps the reordering rows from being redrawn by changes they do not use.
@MainActor
@Observable
final class FolderStore {
    var folders: [MenuBarFolder] = []
    /// The folder the settings window should show next: set by a panel's Settings
    /// button, taken (and cleared) by the window, so the same folder can be asked
    /// for twice in a row.
    var folderToShowInSettings: UUID?

    private let storageURL: URL

    /// Set at launch when folders.json could not be read in full. AppDelegate shows it once.
    private(set) var loadProblem: String?
    private(set) var backupURL: URL?
    /// When the file is unreadable and could not be backed up, saving would overwrite the only
    /// copy of the user's folders, so it is switched off for the run.
    @ObservationIgnored private(set) var savingBlocked = false

    /// The app passes nothing and gets `~/Library/Application Support/MenuBarFolders/folders.json`.
    /// `storageURL` exists so a test can give the store a file of its own: `HOME` does not move
    /// Application Support on macOS, so there was no other way to build a store that could not
    /// touch the user's real folders.
    init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let dir = appSupport.appending(path: "MenuBarFolders", directoryHint: .checkFileSystem)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.storageURL = dir.appending(path: "folders.json", directoryHint: .checkFileSystem)
        }
        load()
    }

    /// Whether any folder has a menu bar icon. Without one the settings window is the only way in:
    /// an LSUIElement app has no Dock icon.
    var hasVisibleFolder: Bool { folders.contains { !$0.isHidden } }

    /// Whether the latest save failed. The next one that works clears it.
    private var saveFailed = false

    /// What to tell the user while changes are not reaching the disk. Every create and rename would
    /// otherwise look as if it worked and be gone at the next launch.
    var saveProblem: String? {
        if savingBlocked { return "Changes are not being saved. folders.json could not be read." }
        return saveFailed ? "The last change was not saved. folders.json could not be written." : nil
    }

    private func load() {
        let result = FolderFile.load(from: storageURL)
        folders = result.folders
        // Close any gaps. A folder that failed to decode leaves a hole in the `order` values, and
        // `createFolder` numbers a new folder by the count, which then ties with a survivor and
        // leaves their relative order to the sort.
        reindex()
        loadProblem = result.problem
        backupURL = result.backupURL
        savingBlocked = result.blocksSaving
    }

    private func save() {
        guard !savingBlocked else {
            NSLog("MenuBarFolders: not saving, folders.json could not be read or copied at launch")
            return
        }
        do {
            let data = try JSONEncoder().encode(folders)
            try data.write(to: storageURL, options: .atomic)
            if saveFailed { saveFailed = false }
        } catch {
            NSLog("MenuBarFolders: could not save folders.json: %@", "\(error)")
            saveFailed = true
        }
    }

    func createFolder(name: String, iconName: String = "folder") {
        guard let name = MenuBarFolder.cleanName(name) else { return }
        let folder = MenuBarFolder(name: name, iconName: iconName, order: folders.count)
        folders.append(folder)
        save()
        syncMenuBar()
    }

    func deleteFolder(_ folder: MenuBarFolder) {
        FolderIcons.forgetCustomIcons(of: folder.id)
        folders.removeAll { $0.id == folder.id }
        reindex()
        save()
        syncMenuBar()
        if !hasVisibleFolder { AppDelegate.shared?.showSettingsWindow() }
    }

    func renameFolder(_ folder: MenuBarFolder, to name: String) {
        guard let name = MenuBarFolder.cleanName(name) else { return }
        change(folder, syncingMenuBar: true) { $0.name = name }
    }

    func updateIcon(for folder: MenuBarFolder, iconName: String, customSVG: String? = nil) {
        FolderIcons.forgetCustomIcons(of: folder.id)
        change(folder, syncingMenuBar: true) {
            $0.iconName = iconName
            $0.customSVG = customSVG
        }
    }

    /// Adds what is not in the folder yet and saves once, however many apps were picked:
    /// a save encodes and writes every folder.
    func addApps(_ apps: [AppEntry], to folder: MenuBarFolder) {
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        var added = false
        for app in apps where !folders[idx].apps.contains(where: { $0.bundleIdentifier == app.bundleIdentifier }) {
            folders[idx].apps.append(app)
            added = true
        }
        if added { save() }
    }

    func removeApp(from folder: MenuBarFolder, app: AppEntry) {
        change(folder) { $0.apps.removeAll { $0.bundleIdentifier == app.bundleIdentifier } }
    }

    func renameApp(in folder: MenuBarFolder, app: AppEntry, to newName: String) {
        guard let fIdx = folders.firstIndex(where: { $0.id == folder.id }),
              let aIdx = folders[fIdx].apps.firstIndex(where: { $0.bundleIdentifier == app.bundleIdentifier }) else { return }
        let customName = newName.isEmpty ? nil : newName
        // A label field that loses focus commits whatever it holds, changed or not.
        guard folders[fIdx].apps[aIdx].customName != customName else { return }
        folders[fIdx].apps[aIdx].customName = customName
        save()
    }

    /// A new width also takes the nearest page size that fills whole rows there.
    func updateColumns(for folder: MenuBarFolder, columns: Int) {
        let columns = MenuBarFolder.clamp(columns, to: MenuBarFolder.columnRange)
        change(folder) {
            guard columns != $0.columnsPerRow else { return }
            $0.columnsPerRow = columns
            $0.itemsPerPage = PageSizes.nearest(to: $0.itemsPerPage, columns: columns)
        }
    }

    func updateItemsPerPage(for folder: MenuBarFolder, itemsPerPage: Int) {
        change(folder) { $0.itemsPerPage = MenuBarFolder.clamp(itemsPerPage, to: MenuBarFolder.itemsPerPageRange) }
    }

    func updateIconSize(for folder: MenuBarFolder, size: Int) {
        guard MenuBarFolder.iconSizes.contains(size) else { return }
        FolderIcons.forgetCustomIcons(of: folder.id)
        change(folder, syncingMenuBar: true) { $0.menuBarIconSize = size }
    }

    func toggleHidden(for folder: MenuBarFolder) {
        change(folder, syncingMenuBar: true) { $0.isHidden.toggle() }
        if !hasVisibleFolder { AppDelegate.shared?.showSettingsWindow() }
    }

    /// Takes the whole order rather than a move: the drop has already applied SwiftUI's
    /// difference to it, and this is the one write that drop makes.
    func reorderFolders(to ordered: [MenuBarFolder]) {
        guard ordered.count == folders.count else { return }
        folders = ordered
        reindex()
        save()
        syncMenuBar()
    }

    func reorderApps(in folder: MenuBarFolder, to ordered: [AppEntry]) {
        change(folder) { if ordered.count == $0.apps.count { $0.apps = ordered } }
    }

    /// Looks the folder up, changes it where it lies and saves. The views hold copies, so nothing
    /// is ever written back from one.
    private func change(_ folder: MenuBarFolder, syncingMenuBar: Bool = false, _ edit: (inout MenuBarFolder) -> Void) {
        guard let index = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        edit(&folders[index])
        save()
        if syncingMenuBar { syncMenuBar() }
    }

    private func reindex() {
        for i in folders.indices {
            folders[i].order = i
        }
    }

    private func syncMenuBar() {
        AppDelegate.shared?.menuBarManager.syncStatusItems()
    }
}
