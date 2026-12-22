import AppKit
import SwiftUI

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    static var shared: AppDelegate!
    private(set) var store: FolderStore!
    private(set) var menuBarManager: MenuBarManager!
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self

        // Set process name (brand book §15.2)
        ProcessInfo.processInfo.processName = AppIdentity.name

        store = FolderStore()
        AppPresence.shared.onReturn = AppEntry.forgetIcon(at:)
        // Every folder's icons, loaded off the main thread before the first panel opens.
        AppEntry.warmIcons(for: store.folders.flatMap { $0.apps.map(\.path) })
        menuBarManager = MenuBarManager(store: store, appDelegate: self)
        menuBarManager.syncStatusItems()
        setupMainMenu()
        UpdateChecker.shared.start()

        // With every folder hidden, or none at all, there is no menu bar icon to click.
        if !store.hasVisibleFolder {
            showSettingsWindow()
        }
        if let problem = store.loadProblem {
            showLoadProblem(problem)
        }
    }

    /// Opening the app again, from Finder or Spotlight, shows the settings window. AppKit does
    /// nothing by itself here, and a menu bar too full to show the icons leaves no other way in.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // After AppKit's own handling, which can bring back a minimized window
        // (imperator-dock-folder).
        Task { showSettingsWindow() }
        return true
    }

    /// Said once at launch when folders.json could not be read in full, so a folder that went
    /// missing is explained instead of silently gone. The unreadable file was already copied
    /// aside by `FolderFile` before anything could write over it.
    private func showLoadProblem(_ problem: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Some folders could not be read"
        var text = problem
        if store.backupURL != nil {
            text += " The original file was kept as a copy next to it."
        }
        if store.savingBlocked {
            text += " Changes will not be saved until this is fixed."
        }
        alert.informativeText = text
        alert.addButton(withTitle: "OK")
        if store.backupURL != nil { alert.addButton(withTitle: "Show Copy") }
        if alert.runModal() == .alertSecondButtonReturn, let backup = store.backupURL {
            NSWorkspace.shared.activateFileViewerSelecting([backup])
        }
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // App menu with Quit (brand book §7.17, §15.2)
        let appMenu = NSMenu()
        // Brand book §10.1: About is the first item under the app name menu.
        appMenu.addItem(withTitle: "About \(AppIdentity.name)",
                        action: #selector(showAbout), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit \(AppIdentity.name)",
                        action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let appMenuItem = NSMenuItem()
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // Edit menu for Cmd+V paste support
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")

        let editMenuItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // Cmd+W and Cmd+M only work when a menu item carries them. performClose goes down the
        // responder chain to the key window, so it closes the settings window and the About panel.
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let windowMenuItem = NSMenuItem(title: "Window", action: nil, keyEquivalent: "")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = mainMenu
    }

    @objc private func showAbout() {
        AboutPanel.show()
    }

    /// Opens the settings window, showing `folderID` when a folder's panel asked for it.
    func showSettingsWindow(showing folderID: UUID? = nil) {
        if let folderID { store.folderToShowInSettings = folderID }
        if let window = settingsWindow {
            // Its content went when it closed: a reopened window gets a fresh one, in
            // the frame it had.
            if window.contentView == nil {
                let frame = window.frame
                window.contentView = settingsContent()
                window.setFrame(frame, display: false)
            }
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 780, height: 500),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = AppIdentity.name
        window.contentView = settingsContent()
        // Centred first, then the saved frame on top of it: centring after the
        // autosave name moved the window back to the middle on every open (20.7).
        window.center()
        window.setFrameAutosaveName("SettingsWindow")
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        settingsWindow = window
        // Closing the window takes its content with it, so SwiftUI's onDisappear removes
        // the grid's event monitors and the drive observers. They stayed until quit, and
        // an Escape monitor left by a window closed while arranging took Escape from every
        // panel.
        _ = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: window, queue: .main
        ) { [weak window] _ in
            MainActor.assumeIsolated { window?.contentView = nil }
        }
    }

    private func settingsContent() -> NSView {
        NSHostingView(rootView: ContentView().environment(store))
    }
}
