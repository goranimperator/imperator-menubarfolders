## Changes

- The app follows the Imperator brandbook. The menu bar panel opens directly under the menu bar, and its corners match the menu bar panels of macOS 27.3. Every band of the panel has the same spacing.
- The folder icons are Apple's own SF Symbols. A folder that used one of the old icons gets the symbol that replaced it, and the search still finds a symbol by its old name. Pasted SVG icons work as before.
- The menu bar icon can be any size from 12 to 22 points. 18 is still the default.
- Folders in the sidebar and apps in the grid reorder with macOS's own drag to reorder. The item lifts, and the others move out of its way.
- To arrange the grid, hold an app until the icons wiggle, then drag it without letting go. You can also press Arrange and then drag an app. To move it to another page, hold it at the side edge of the grid until the page turns. A click between the apps, Done or Escape ends arranging.
- Settings in a folder's panel opens the settings window on that folder.
- In the app picker, a selected app shows a plain checkmark in the text colour. Choose App… is now called Choose and sits at the right.
- A dropped app glides into its place.
- The selected folder in the sidebar is grey instead of red, and so is the page-shape preview.
- Nothing changes when the pointer moves over a button. A button dims only while you press it. The app icons in the menu bar panel still react to the pointer.
- The eye and trash buttons are always shown on the folders in the sidebar. Folder names are 13pt.
- Open at Login shows the same setting in the panel and in the sidebar, read from macOS each time it shows.
- In the sidebar's settings, Check for updates comes last. An available update shows as a white dot on the Settings header, and the update text is grey, not red.
- The button that gives an app back its own name uses the Imperator reset icon.
- To rename a folder, double-click its name.
- The settings window opens where you left it.
- The About panel shows the website as www.goranimperator.com.
- Pasting incomplete SVG markup into a folder icon no longer quits the app.

Your folders and settings are unchanged.

Imperator MenuBarFolders now requires macOS 27.3 or later on Apple silicon. Version 1.1.5.5 required macOS 14.

The app is signed with a self-signed certificate and is not notarized, so Gatekeeper blocks the first launch. To open it, right-click the app and choose Open, or run `xattr -dr com.apple.quarantine "/Applications/Imperator MenuBarFolders.app"`. A downloaded update meets Gatekeeper again, so run the command once more after each update.
