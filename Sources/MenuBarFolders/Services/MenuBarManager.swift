import AppKit
import SwiftUI
import ObjectiveC

private var folderIDKey: UInt8 = 0

@MainActor
class MenuBarManager: NSObject {
    /// The menu bar items in the order they were created, which is the order macOS lays them out
    /// in. An item belongs to a position, not to a folder: reordering the folders moves which
    /// folder each position shows. `syncStatusItems` used to keep one item per folder for good, so
    /// dragging the sidebar rows changed nothing in the menu bar until the next launch created the
    /// items in the new order.
    private var slots: [NSStatusItem] = []
    /// Which of those items currently shows each folder.
    private var statusItems: [UUID: NSStatusItem] = [:]
    private var popovers: [UUID: MenuBarPanel] = [:]
    private var activePopoverID: UUID?
    private let store: FolderStore
    private weak var appDelegate: AppDelegate?

    init(store: FolderStore, appDelegate: AppDelegate) {
        self.store = store
        self.appDelegate = appDelegate
        super.init()
    }

    func syncStatusItems() {
        // A hidden folder keeps its apps and its row in the settings window, but
        // owns no status item, so it draws nothing in the menu bar.
        let visible = store.folders.filter { !$0.isHidden }
        let visibleIDs = Set(visible.map { $0.id })

        // A folder that is hidden or deleted gives up its position.
        for id in Set(statusItems.keys).subtracting(visibleIDs) {
            removeStatusItem(for: id)
        }

        // A folder that has none yet gets a new one after the existing ones.
        while slots.count < visible.count {
            slots.append(makeSlot())
        }

        // Position i shows the i-th visible folder, so the menu bar follows the sidebar.
        var assigned: [UUID: NSStatusItem] = [:]
        for (folder, slot) in zip(visible, slots) {
            assigned[folder.id] = slot
        }

        // A panel hangs off the icon it was opened from. If that position now shows another
        // folder, the panel would sit under the wrong icon, so it closes.
        for (id, old) in statusItems where assigned[id] !== old {
            closePopover(for: id)
        }

        statusItems = assigned
        for folder in visible {
            if let slot = statusItems[folder.id] { configure(slot, for: folder) }
        }
    }

    private func makeSlot() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.target = self
        item.button?.action = #selector(statusItemClicked(_:))
        return item
    }

    private func configure(_ item: NSStatusItem, for folder: MenuBarFolder) {
        guard let button = item.button else { return }
        button.image = statusBarIcon(for: folder)
        button.toolTip = folder.name
        objc_setAssociatedObject(button, &folderIDKey, folder.id.uuidString, .OBJC_ASSOCIATION_RETAIN)
    }

    private func statusBarIcon(for folder: MenuBarFolder) -> NSImage {
        if let img = folderStatusIcon(folder, size: CGFloat(folder.menuBarIconSize)) { return img }
        let fallback = NSImage(systemSymbolName: "folder", accessibilityDescription: folder.name)!
        fallback.isTemplate = true
        return fallback
    }

    private func removeStatusItem(for id: UUID) {
        if let item = statusItems.removeValue(forKey: id) {
            NSStatusBar.system.removeStatusItem(item)
            slots.removeAll { $0 === item }
        }
        // Close it, not just forget it. Dropping the reference left the panel on screen when its
        // folder was hidden or deleted from the settings window: the panel's own dismiss monitor
        // does not see clicks inside this app, so it stayed until the next click elsewhere.
        popovers.removeValue(forKey: id)?.close()
        if activePopoverID == id { activePopoverID = nil }
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        guard let idString = objc_getAssociatedObject(sender, &folderIDKey) as? String,
              let folderID = UUID(uuidString: idString) else { return }

        if activePopoverID == folderID, let popover = popovers[folderID], popover.isShown {
            closePopover(for: folderID)
            return
        }

        if let activeID = activePopoverID {
            closePopover(for: activeID)
        }

        showPopover(for: folderID, relativeTo: sender)
    }

    /// The height a panel can have under `button`: from its top edge, the status item
    /// window's bottom (brandbook 6.1), down to the bottom of the visible screen, less
    /// a margin.
    private static func roomBelowMenuBar(for button: NSStatusBarButton) -> CGFloat {
        guard let window = button.window,
              let visible = (window.screen ?? NSScreen.main)?.visibleFrame else { return .greatestFiniteMagnitude }
        return window.frame.minY - visible.minY - screenMargin
    }

    private static let screenMargin: CGFloat = 8

    private func showPopover(for folderID: UUID, relativeTo button: NSStatusBarButton) {
        guard let folder = store.folders.first(where: { $0.id == folderID }) else { return }

        let cols = folder.columnsPerRow
        // A page is rigid and nothing scrolls inside it, so a tall page shape on
        // a short display would make the panel taller than the room under the
        // menu bar, and its header and footer, Quit and Settings with them, would
        // run off the screen. Reduce what a page holds instead: fewer apps per
        // page, more pages, everything still reachable.
        let room = Self.roomBelowMenuBar(for: button)
        let fitting = FolderPopoverView.slotsThatFit(
            availableHeight: FolderPopoverView.availableGridHeight(totalAvailable: room),
            columns: cols
        )
        let perPage = max(1, min(folder.itemsPerPage, fitting))
        let gridHeight = FolderPopoverView.calculateGridHeight(appCount: folder.apps.count, columns: cols, itemsPerPage: perPage)
        let totalHeight = FolderPopoverView.calculateTotalHeight(appCount: folder.apps.count, columns: cols, itemsPerPage: perPage)
        let totalWidth = FolderPopoverView.calculateWidth(columns: cols)

        let popoverView = FolderPopoverView(
            folder: folder,
            itemsPerPage: perPage,
            gridHeight: gridHeight,
            onOpenApp: { [weak self] app in
                self?.closePopover(for: folderID)
                NSWorkspace.shared.open(app.url)
            },
            onOpenSettings: { [weak self] in
                self?.closePopover(for: folderID)
                // The settings window opens on the folder whose panel this is.
                self?.appDelegate?.showSettingsWindow(showing: folderID)
            },
            onShowAbout: { [weak self] in
                self?.closePopover(for: folderID)
                AboutPanel.show()
            },
            onQuit: {
                NSApplication.shared.terminate(nil)
            }
        )
        // A MenuBarPanel rather than an NSPopover. macOS 27 draws its own menu
        // bar panels as plain rounded rectangles with no arrow and no animation,
        // and the book's class draws the same: a 16.75pt continuous corner, its
        // top edge on the menu bar (brandbook 6.1). An NSPopover draws none of
        // that and exposes none of it for adjustment.
        //
        // It also brings the dismissal this app used to hand-write: the panel's
        // own monitor leaves the status item's click to the button's action, so
        // the toggle no longer races a panel that closed itself first.
        let panel = MenuBarPanel(content: popoverView, width: totalWidth)
        // The grid's height is calculated, not measured: the rows are laid out
        // by hand and a fitting size a point short opens the panel clipped.
        panel.contentHeight = { totalHeight }
        panel.onClose = { [weak self, weak panel] in
            guard let self else { return }
            if self.activePopoverID == folderID { self.activePopoverID = nil }
            // Escape and an outside click close the panel without going through `closePopover`,
            // and the dead panel, its hosting view and the folder it was built from stayed in
            // `popovers` until that icon was clicked again. Only this panel is dropped: the
            // folder may already have a newer one.
            if let panel, self.popovers[folderID] === panel {
                self.popovers.removeValue(forKey: folderID)
            }
        }

        popovers[folderID] = panel
        activePopoverID = folderID

        panel.show(from: button)
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKey()
    }

    private func closePopover(for folderID: UUID) {
        // Removed with the close: a closed panel was kept in `popovers` until its folder was
        // opened again or removed.
        popovers.removeValue(forKey: folderID)?.close()
        if activePopoverID == folderID { activePopoverID = nil }
    }
}
