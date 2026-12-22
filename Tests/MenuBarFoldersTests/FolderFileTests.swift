import Foundation
import Testing
@testable import MenuBarFolders

struct FolderFileTests {
    private func copies(in dir: URL, _ prefix: String) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: dir.fileSystemPath).filter { $0.hasPrefix(prefix) }
    }

    @Test func oneBadFolderCostsOneFolder() throws {
        let file = try scratchDirectory().appending(path: "folders.json")
        try Data("[\(folderJSON(name: "Good")),{\"id\":1}]".utf8).write(to: file)
        let result = FolderFile.load(from: file)
        #expect(result.folders.map(\.name) == ["Good"])
        #expect(result.problem != nil)
        #expect(result.backupURL != nil)
        #expect(!result.blocksSaving)
    }

    @Test func aFileFromANewerVersionIsKeptAside() throws {
        let dir = try scratchDirectory()
        let file = dir.appending(path: "folders.json")
        try Data("[\(folderJSON(extra: #","fromTheFuture":1"#))]".utf8).write(to: file)
        let result = FolderFile.load(from: file)
        #expect(result.folders.count == 1)
        #expect(result.problem == nil)
        #expect(try copies(in: dir, "folders.newer-").count == 1)
    }

    @Test func theSameDamagedFileIsKeptOnce() throws {
        let dir = try scratchDirectory()
        let file = dir.appending(path: "folders.json")
        try Data("not json".utf8).write(to: file)
        for day in 1...3 { _ = FolderFile.load(from: file, now: Date(timeIntervalSince1970: Double(day) * 86_400)) }
        #expect(try copies(in: dir, "folders.unreadable-").count == 1)
    }

    /// Each damaged file that differs leaves a copy, and nothing ever took one away.
    @Test func onlyTheNewestCopiesAreKept() throws {
        let dir = try scratchDirectory()
        let file = dir.appending(path: "folders.json")
        for day in 1...8 {
            try Data("damaged \(day)".utf8).write(to: file)
            _ = FolderFile.load(from: file, now: Date(timeIntervalSince1970: Double(day) * 86_400))
        }
        let kept = try copies(in: dir, "folders.unreadable-").sorted()
        #expect(kept == (4...8).map { "folders.unreadable-\($0 * 86_400).json" })
    }

    @Test func valuesOutsideTheLimitsAreBroughtInside() throws {
        let folder = try decodeFolder(folderJSON(extra: #","columnsPerRow":0,"itemsPerPage":900,"menuBarIconSize":99"#))
        #expect(folder.columnsPerRow == 2)
        #expect(folder.itemsPerPage == 30)
        #expect(folder.menuBarIconSize == MenuBarFolder.defaultIconSize)
    }
}
