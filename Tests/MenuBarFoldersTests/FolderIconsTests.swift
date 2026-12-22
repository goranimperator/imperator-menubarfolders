import AppKit
import Foundation
import Testing
@testable import MenuBarFolders

struct FolderIconsTests {
    /// A search and replace of `.path` once broke a name in the list, and the picker showed an empty cell.
    @Test func everyIconNameIsASymbolMacOSHas() {
        let missing = Set(FolderIcons.symbols + Array(FolderIcons.formerNames.values))
            .filter { NSImage(systemSymbolName: $0, accessibilityDescription: nil) == nil }
        #expect(missing.isEmpty)
    }

    /// 1.2.0.0 wrote the broken name to folders.json for a folder that had the older "activity" icon.
    @Test func aFolderSavedWithTheBrokenNameGetsItsIconBack() throws {
        let folder = try decodeFolder(folderJSON(icon: "waveform.fileSystemPath.ecg"))
        #expect(NSImage(systemSymbolName: folder.iconName, accessibilityDescription: nil) != nil)
    }

    nonisolated private static let line = #"<path d="M4 4L20 20" stroke="black"/>"#
    nonisolated private static let good = #"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">\#(line)</svg>"#

    /// What the picker previews, the menu bar can draw. The picker used to preview markup macOS
    /// cannot read, and the menu bar then showed a plain folder.
    @Test(arguments: [
        good,
        "<svg viewBox='0 0 24 24'>\(line)</svg>",
        #"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">\#(line)"#,
        #"<svg viewBox="0 0 24 24"><path stroke-width=2 d="M4 4L20 20"/></svg>"#,
        #"<svg><path d="L5 5"/>"#,
        "not an icon",
    ])
    func thePickerPreviewsOnlyWhatTheMenuBarCanDraw(svg: String) {
        let preview = FolderIcons.makePreviewImage(svg, size: 40, color: .white)
        let menuBar = FolderIcons.statusBarImageFromSVG(svg, folder: UUID(), size: 18)
        #expect((preview == nil) == (menuBar == nil))
    }

    @Test func anIconPastedWithThePageAroundItIsFound() {
        let page = "<div class=\"icon\">\n\(Self.good)\n</div>"
        #expect(FolderIcons.makePreviewImage(page, size: 40, color: .white) != nil)
        #expect(FolderIcons.statusBarImageFromSVG(page, folder: UUID(), size: 18) != nil)
    }

    private func box(width: Int, height: Int) -> String {
        #"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 \#(width) \#(height)"><rect width="\#(width)" height="\#(height)"/></svg>"#
    }

    @Test func aWideIconKeepsItsShape() throws {
        let svg = box(width: 48, height: 24)
        for image in [FolderIcons.makePreviewImage(svg, size: 24, color: .white),
                      FolderIcons.statusBarImageFromSVG(svg, folder: UUID(), size: 18)] {
            let drawn = drawnBox(of: try #require(image))
            #expect(drawn == CGRect(x: 0, y: 18, width: 72, height: 36))
        }
    }

    @Test func aTallIconKeepsItsShape() throws {
        let svg = box(width: 24, height: 48)
        for image in [FolderIcons.makePreviewImage(svg, size: 24, color: .white),
                      FolderIcons.statusBarImageFromSVG(svg, folder: UUID(), size: 18)] {
            let drawn = drawnBox(of: try #require(image))
            #expect(drawn == CGRect(x: 18, y: 0, width: 36, height: 72))
        }
    }

    @Test func aSquareIconFillsItsSquare() throws {
        let image = try #require(FolderIcons.statusBarImageFromSVG(box(width: 24, height: 24), folder: UUID(), size: 18))
        #expect(drawnBox(of: image) == CGRect(x: 0, y: 0, width: 72, height: 72))
        #expect(image.isTemplate)
        #expect(image.size == NSSize(width: 18, height: 18))
    }
}
