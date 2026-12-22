import CoreGraphics
import Testing
@testable import MenuBarFolders

struct PanelHeightTests {
    /// The row of dots under a folder with more than one page was left out when the rows that
    /// fit were counted, so the panel could come out 25 points taller than the screen had room for.
    @Test func thePanelIsNeverTallerThanTheRoom() {
        var worst: CGFloat = 0
        for room in stride(from: CGFloat(300), through: 1200, by: 3) {
            for columns in 2...6 {
                for wanted in [4, 6, 9, 12, 16, 20] {
                    for count in [3, 10, 60] {
                        let page = FolderPopoverView.itemsPerPage(wanted, appCount: count, columns: columns, room: room)
                        let height = FolderPopoverView.calculateTotalHeight(appCount: count, columns: columns, itemsPerPage: page)
                        worst = max(worst, height - room)
                    }
                }
            }
        }
        #expect(worst <= 0)
    }

    @Test func aPageKeepsItsSizeWhenThereIsRoom() {
        #expect(FolderPopoverView.itemsPerPage(9, appCount: 40, columns: 3, room: 1000) == 9)
        #expect(FolderPopoverView.itemsPerPage(20, appCount: 40, columns: 2, room: 1000) == 20)
    }

    @Test func aPageHoldsARowHoweverLittleRoomThereIs() {
        #expect(FolderPopoverView.itemsPerPage(9, appCount: 40, columns: 3, room: 50) == 3)
    }
}
