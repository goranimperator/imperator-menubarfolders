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
        } catch {
            // Not silent any more: a failed save used to vanish, and the next launch then
            // opened on the old file with nothing to say why.
            NSLog("MenuBarFolders: could not save folders.json: \(error)")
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
        // With no folders there are no status items, and an LSUIElement app has no
        // Dock icon -- closing the settings window would leave no way back in.
        if folders.isEmpty {
            AppDelegate.shared?.showSettingsWindow()
        }
    }

    func renameFolder(_ folder: MenuBarFolder, to name: String) {
        guard let name = MenuBarFolder.cleanName(name),
              let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[idx].name = name
        save()
        syncMenuBar()
    }

    func updateIcon(for folder: MenuBarFolder, iconName: String, customSVG: String? = nil) {
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        FolderIcons.forgetCustomIcons(of: folder.id)
        folders[idx].iconName = iconName
        folders[idx].customSVG = customSVG
        save()
        syncMenuBar()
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
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[idx].apps.removeAll { $0.bundleIdentifier == app.bundleIdentifier }
        save()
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

    func updateColumns(for folder: MenuBarFolder, columns: Int) {
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[idx].columnsPerRow = MenuBarFolder.clamp(columns, to: MenuBarFolder.columnRange)
        save()
    }

    func updateItemsPerPage(for folder: MenuBarFolder, itemsPerPage: Int) {
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[idx].itemsPerPage = MenuBarFolder.clamp(itemsPerPage, to: MenuBarFolder.itemsPerPageRange)
        save()
    }

    func updateIconSize(for folder: MenuBarFolder, size: Int) {
        guard MenuBarFolder.iconSizes.contains(size),
              let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        FolderIcons.forgetCustomIcons(of: folder.id)
        folders[idx].menuBarIconSize = size
        save()
        syncMenuBar()
    }

    func toggleHidden(for folder: MenuBarFolder) {
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[idx].isHidden.toggle()
        save()
        syncMenuBar()
        // Hiding the last visible folder leaves no status items, and an
        // LSUIElement app has no Dock icon, so closing the settings window would
        // leave no way back in. Same trap as deleting the last folder.
        if folders.allSatisfy({ $0.isHidden }) {
            AppDelegate.shared?.showSettingsWindow()
        }
    }

    /// Takes the whole order rather than a move, because the rows reorder by hand
    /// now: the list has already settled into this arrangement by the time the
    /// drag ends, and this is the one write that drop makes.
    func reorderFolders(to ordered: [MenuBarFolder]) {
        guard ordered.count == folders.count else { return }
        folders = ordered
        reindex()
        save()
        syncMenuBar()
    }

    func reorderApps(in folder: MenuBarFolder, to ordered: [AppEntry]) {
        guard let idx = folders.firstIndex(where: { $0.id == folder.id }),
              ordered.count == folders[idx].apps.count else { return }
        folders[idx].apps = ordered
        save()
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
