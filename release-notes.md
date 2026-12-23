## Changes

- Right-click a folder in the sidebar to hide it from the menu bar or show it again, to rename it or to delete it. Before, the menu could only delete.
- Right-click an app in the settings window and choose Rename to give it a name of your own. VoiceOver has Rename as an action on each app.
- Double-click a folder's name in the sidebar to rename it there. Return or a click elsewhere saves the name, and Escape keeps the old one.

Your folders and settings are unchanged. If you come from 1.2.0.0 or earlier, read the [notes for 1.2.0.1](https://github.com/goranimperator/imperator-menubarfolders/releases/tag/v1.2.0.1) too. That release has most of the changes.

Requires macOS 27.3 or later on Apple silicon.

The app is signed with a self-signed certificate and is not notarized, so Gatekeeper blocks the first launch. To open it, run `xattr -dr com.apple.quarantine "/Applications/Imperator MenuBarFolders.app"`. Or open the app once, choose Done, and then choose Open Anyway in System Settings > Privacy & Security. A downloaded update meets Gatekeeper again, so do the same after each update.
