import AppKit
import Testing
@testable import MenuBarFolders

struct AppDiscoveryTests {
    private func app(_ name: String, in folder: String = "", menuBar: Bool = false) -> DiscoveredApp {
        DiscoveredApp(url: URL(filePath: "\(folder)/\(name).app"), name: name, bundleIdentifier: name,
                      isMenuBarApp: menuBar, icon: NSImage())
    }

    @Test func menuBarAppsComeFirstAndEachHalfIsByName() {
        let apps = [app("mail"), app("Zoom", menuBar: true), app("Books"), app("clock", menuBar: true)]
        #expect(apps.sorted(by: AppDiscovery.inOrder).map(\.name) == ["clock", "Zoom", "Books", "mail"])
    }

    @Test func aFileChosenByHandTakesThePlaceOfTheCopyTheSearchFound() {
        let list = AppDiscovery.adding([app("Mail", in: "/Mine")], to: [app("Books"), app("Mail"), app("Notes")])
        #expect(list.map(\.url.fileSystemPath) == ["/Books.app", "/Mine/Mail.app", "/Notes.app"])
    }
}
