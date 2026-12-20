## Changes

- The menu bar panel closes when you switch to another app, like the menu bar panels of macOS. It opens and closes at once, with no animation.
- The menu bar panel uses less processor time when you move the pointer over the icons or swipe between pages.
- The app icons load in the background when the app starts, not when the first panel opens. The Open at Login switches read their setting from macOS in the background too.
- The settings window checks for missing apps and lists your drives in the background. Before, it checked every app on disk on every step of a swipe, and a slow network share or a sleeping disk could freeze it.
- An app on a drive that was not connected gets its own icon back when you connect the drive again.
- A folder that you drop in the sidebar glides into its place, like an app that you drop in the grid.
- While you arrange apps, a click anywhere beside an icon stops arranging. Before, the click had to land in the narrow gap between two icons.
- While you arrange the grid, only the page you see and the pages next to it wiggle, at 30 frames a second. Arranging uses less processor time.
- Escape in a menu bar panel closes the panel while the settings window is arranging apps. Before, the settings window took the Escape, even after it was closed.
- Closing the settings window frees the memory it used.
- In the app picker, Added is easier to read, and closing the picker stops its scan of your apps.

Your folders and settings are unchanged.

Requires macOS 27.3 or later on Apple silicon.

The app is signed with a self-signed certificate and is not notarized, so Gatekeeper blocks the first launch. To open it, right-click the app and choose Open, or run `xattr -dr com.apple.quarantine "/Applications/Imperator MenuBarFolders.app"`. A downloaded update meets Gatekeeper again, so run the command once more after each update.
