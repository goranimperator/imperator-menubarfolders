import Foundation
import Testing
@testable import MenuBarFolders

struct AppLocationTests {
    private func app(_ name: String, in dir: URL, exists: Bool = true) throws -> URL {
        let url = dir.appending(path: name, directoryHint: .isDirectory)
        if exists { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) }
        return url
    }

    @Test func anAppStillInItsPlaceIsOpenedThere() throws {
        let dir = try scratchDirectory()
        let here = try app("Game.app", in: dir), other = try app("Other/Game.app", in: dir)
        #expect(AppLocation.find(here) { other } == here)
    }

    /// A click on an app that had been moved closed the panel and did nothing more.
    @Test func anAppThatHasBeenMovedIsOpenedWhereItIsNow() throws {
        let dir = try scratchDirectory()
        let before = try app("Downloads/Game.app", in: dir, exists: false), now = try app("Applications/Game.app", in: dir)
        #expect(AppLocation.find(before) { now } == now)
    }

    @Test func anAppInTheTrashIsNotOpened() throws {
        let dir = try scratchDirectory()
        let before = try app("Game.app", in: dir, exists: false), trashed = try app(".Trash/Game.app", in: dir)
        #expect(AppLocation.find(before) { trashed } == nil)
    }

    @Test func anAppThatIsNowhereIsNotFound() throws {
        let before = try app("Game.app", in: scratchDirectory(), exists: false)
        #expect(AppLocation.find(before) { nil } == nil)
        #expect(AppLocation.find(before) { before } == nil)
    }
}
