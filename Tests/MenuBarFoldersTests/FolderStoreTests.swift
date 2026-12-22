import Foundation
import Testing
@testable import MenuBarFolders

struct FolderStoreTests {
    private func store(_ folders: String...) throws -> (store: FolderStore, file: URL) {
        let file = try scratchDirectory().appending(path: "folders.json")
        if !folders.isEmpty { try Data("[\(folders.joined(separator: ","))]".utf8).write(to: file) }
        return (FolderStore(storageURL: file), file)
    }

    private func app(_ id: String) -> AppEntry {
        AppEntry(bundleIdentifier: id, name: id, path: "/Applications/\(id).app", isMenuBarApp: false)
    }

    /// Without a visible folder there is no menu bar icon, and the app has no Dock icon either. It
    /// used to start that way when every folder was hidden, with no window and no way in.
    @Test func aVisibleFolderIsTheOnlyWayIn() throws {
        #expect(try store().store.hasVisibleFolder == false)
        #expect(try store(folderJSON(hidden: true), folderJSON(hidden: true)).store.hasVisibleFolder == false)
        #expect(try store(folderJSON(hidden: true), folderJSON()).store.hasVisibleFolder)
    }

    @Test func aChangeThatCouldNotBeSavedIsTold() throws {
        let (store, file) = try store()
        let dir = file.deletingLastPathComponent().fileSystemPath
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: dir)
        store.createFolder(name: "Lost")
        #expect(store.saveProblem != nil)

        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir)
        store.createFolder(name: "Kept")
        #expect(store.saveProblem == nil)
        #expect(FolderFile.load(from: file).folders.map(\.name) == ["Lost", "Kept"])
    }

    @Test func anUnreadableFileTurnsSavingOff() throws {
        let file = try scratchDirectory().appending(path: "folders.json")
        try FileManager.default.createDirectory(at: file, withIntermediateDirectories: true)
        let store = FolderStore(storageURL: file)
        #expect(store.savingBlocked)
        #expect(store.saveProblem != nil)
    }

    /// A new width takes the nearest page size that fills whole rows. Until then a saved size that
    /// does not is kept, also when the width it already has is picked again.
    @Test func aNewWidthKeepsThePageInWholeRows() throws {
        let store = try store(folderJSON(extra: #","columnsPerRow":4,"itemsPerPage":9"#)).store
        let shown = store.folders[0]   // the copy a view holds, older than the store after the first change
        func page(at columns: Int) -> [Int] {
            store.updateColumns(for: shown, columns: columns)
            return [store.folders[0].columnsPerRow, store.folders[0].itemsPerPage]
        }
        #expect(page(at: 4) == [4, 9])
        #expect(page(at: 5) == [5, 10])
        #expect(page(at: 99) == [6, 12])
        #expect(page(at: 4) == [4, 12])
    }

    @Test func everyChangeToAFolderReachesTheFile() throws {
        let (store, file) = try store(folderJSON(name: "One"), folderJSON(name: "Two"))
        let one = store.folders[0], two = store.folders[1]
        store.renameFolder(one, to: "  First  ")
        store.renameFolder(two, to: "   ")
        store.updateIcon(for: one, iconName: "star", customSVG: "<svg/>")
        store.updateColumns(for: one, columns: 99)
        store.updateItemsPerPage(for: one, itemsPerPage: 1)
        store.updateIconSize(for: one, size: 14)
        store.updateIconSize(for: two, size: 999)
        store.toggleHidden(for: two)
        store.addApps([app("a"), app("b"), app("a")], to: one)
        store.addApps([app("b"), app("c")], to: one)
        store.renameApp(in: one, app: app("b"), to: "Bee")
        store.removeApp(from: one, app: app("a"))
        store.reorderApps(in: one, to: [app("c"), store.folders[0].apps[0]])

        let saved = FolderFile.load(from: file).folders
        #expect(saved.map(\.name) == ["First", "Two"])
        #expect(saved[0].iconName == "star")
        #expect(saved[0].customSVG == "<svg/>")
        #expect(saved[0].columnsPerRow == 6)
        #expect(saved[0].itemsPerPage == 2)
        #expect(saved.map(\.menuBarIconSize) == [14, 18])
        #expect(saved.map(\.isHidden) == [false, true])
        #expect(saved[0].apps.map(\.displayName) == ["c", "Bee"])
    }

    @Test func foldersCanBeMovedAndDeleted() throws {
        let (store, file) = try store(folderJSON(name: "One"), folderJSON(name: "Two"), folderJSON(name: "Three"))
        store.reorderFolders(to: [store.folders[2], store.folders[0], store.folders[1]])
        store.deleteFolder(store.folders[1])
        store.createFolder(name: "Four")
        let saved = FolderFile.load(from: file).folders
        #expect(saved.map(\.name) == ["Three", "Two", "Four"])
        #expect(saved.map(\.order) == [0, 1, 2])
    }

    @Test(arguments: [(0, "0 apps"), (1, "1 app"), (2, "2 apps"), (41, "41 apps")])
    func theNumberOfAppsReadsAsASentence(count: Int, text: String) {
        #expect(appCountText(count) == text)
    }
}
