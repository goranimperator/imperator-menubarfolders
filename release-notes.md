## Changes

- When you open the app again from Finder or Spotlight, the settings window opens. It also opens at launch if every folder is hidden. Before, the app then had no icon and no window.
- If you move an app after you add it to a folder, the folder opens it from its new place. If the app is gone, a message says so. Before, the click did nothing.
- If a change cannot be saved, a line at the top of the sidebar says so until a save works again.
- A page follows the pointer when you drag it sideways with the mouse. Before, it shook and moved at half speed if the drag started on an icon in the panel or between two icons in the settings window.
- One notch of a mouse wheel turns a page. Before, it took two, and a wheel that reports fine steps did not turn a page when you rolled it up or down.
- An app that you drop on a page stays on that page. Before, it could end up on the page before it.
- The Per page menu has the sizes that fill whole rows, and a new Per row takes the nearest of them. A size you have saved stays until you change it.
- A pasted SVG icon keeps its proportions and looks the same in the settings window and in the menu bar. Before, a wide icon was stretched to a square.
- The heartbeat icon is back. In 1.2.0.0 its place in the icon picker was empty, and a folder that used it got the plain folder icon.
- An external drive keeps its scan switch when you rename the drive, and two drives with the same name have a switch each.
- An app that you pick with Choose Apps… stays in the list when the search for apps ends.
- An update that the app has found stays in Settings after a restart, until you install it. When you switch Check for updates off and on again, the app checks at once.
- VoiceOver reads each app once, and the buttons on an app or a folder say which one they act on. The menu bar icons and the page dots have names too.
- The panel leaves room for its page dots. Before, a panel with many rows could be a little too tall for a small display.
- When you drag between pages in the settings window, the app no longer redraws every icon at each step.
- The app is signed with the hardened runtime, so other programs cannot load their code into it.

Your folders and settings are unchanged.

Requires macOS 27.3 or later on Apple silicon.

The app is signed with a self-signed certificate and is not notarized, so Gatekeeper blocks the first launch. To open it, run `xattr -dr com.apple.quarantine "/Applications/Imperator MenuBarFolders.app"`. Or open the app once, choose Done, and then choose Open Anyway in System Settings > Privacy & Security. A downloaded update meets Gatekeeper again, so do the same after each update.
