# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build

```bash
make install
```

Builds release with SPM, bundles as .app, codesigns with the self-signed `Imperator Dev` identity,
installs to /Applications, and launches. `make install` already kills the running instance first.
Other targets: `make test`, `make run`, `make clean`.

The build passes `-platform_version macos $(MIN_MACOS) $(SDK_VERSION)` to the linker, `MIN_MACOS`
being 27.3. AppKit picks the generation of a control from the `sdk` field in `LC_BUILD_VERSION`, and
SwiftPM stamps that from `platforms:` rather than the SDK it built against, so without the flag the
binary reports `sdk 27.3` whatever SDK built it. The minimum is 27.3 in three places, kept equal:
`platforms: [.macOS("27.3")]` in Package.swift, `LSMinimumSystemVersion` in Info.plist and
`MIN_MACOS` in the Makefile. `make build` stops if they disagree, and stops after linking unless the
binary is arm64 only with `minos 27.3`. Verify with:
`otool -l "build/Imperator MenuBarFolders.app/Contents/MacOS/MenuBarFolders" | awk '/LC_BUILD_VERSION/,/^$/'`

The app is signed with the hardened runtime (`CODESIGN` in the Makefile). `DropLanding`'s wrapped drop
was tested under it and works.

Signing must use a stable identity, not ad-hoc. The login item registration is keyed to the bundle's
designated requirement, and ad-hoc signing mints a new cdhash per build, so every update would look
like a different app and drop the registration. Override only for throwaway builds:
`make build CODESIGN_IDENTITY=-`

## Tests

```bash
make test
```

Swift Testing, in `Tests/MenuBarFoldersTests`. Nothing there may touch the user's folders, settings
or the network: a store gets `FolderStore(storageURL:)` with a file in the temporary directory, an
`UpdateChecker` gets `MemoryDefaults` and an answer of its own through `fetch`. Write the test
first and watch it fail.

## Release

```bash
make dist VERSION=1.0.0
```

Builds a zip in `dist/`. Touches nothing in git or on the remote.

```bash
make release VERSION=1.0.0
```

Bumps `Resources/Info.plist`, commits, tags `v1.0.0`, pushes, and publishes a GitHub release with
the zip attached. The target is in `imperator.mk`, included at the end of the Makefile and generated
from the brand book's template: do not edit it in this repo; change the template and run the brand
book sync instead. The release notes are `release-notes.md` (`RELEASE_NOTES_FILE`): write them there
and commit them before the release. Needs `gh` and a clean working tree, and also stops on an
untracked file in `Sources` or `Resources`, a branch other than `main`, a version that is not newer
than the newest tag, and a tag or release that already exists. `CFBundleVersion` comes from
`git rev-list --count HEAD` and is never hand-edited. `release` stamps that count plus one
(`RELEASE_BUILD_NUMBER`), because the Release commit it is about to make is the one that gets
tagged. It used to stamp the count as it stood, so every release was one behind its own tag.
Full checklist:
`~/.claude/skills/imperator-release/SKILL.md`.

## Architecture

- **SPM** (Package.swift): swift-tools-version 6.4 with `swiftLanguageMode(.v6)`,
  `defaultIsolation(MainActor.self)`, `NonisolatedNonsendingByDefault`, `InferIsolatedConformances`
  and `MemberImportVisibility` (the brand book's house Swift set), deployment target macOS 27.3.
  Everything is `@MainActor` unless it says `nonisolated` or `@concurrent`, and the compiler rejects
  data races rather than warning about them
- **LSUIElement**: menu bar only, no dock icon
- **MVVM**: FolderStore (`@Observable`) → Views, read with `@Environment(FolderStore.self)`
- **Persistence**: `~/Library/Application Support/MenuBarFolders/folders.json`, read by
  `FolderFile.load`. Each folder is decoded on its own, so one bad entry costs one folder and not
  all of them. Whenever anything could not be read, the file is first copied byte for byte to
  `folders.unreadable-<unix time>.json` beside it, unless a copy of exactly those bytes is already
  there (the name carries the time, so without that check a damaged file that was never saved gained
  a copy on every launch), and AppDelegate says so at launch with a Show Copy button. The five newest
  copies of each kind stay. A file with a
  key this version does not know, from a newer build, decodes without a word and would lose that
  key on the next save, so it is copied aside once as `folders.newer-<time>.json`, with no alert:
  nothing was lost at load. The known keys come from `Mirror` on the types, so adding a property
  cannot leave the list behind. If the file cannot be read or copied at all, `savingBlocked`
  switches saving off for the run, because the next write would replace the only copy, and a banner
  at the top of the sidebar says so, since the alert is easy to dismiss and every later change
  would look as if it worked. After a load `reindex()` closes the gaps a lost folder leaves in
  `order`, or a new folder would tie with a survivor. `FolderStore(storageURL:)` takes a file of its
  own: `HOME` does not move Application Support on macOS, so a test had no other way to build a store
  that cannot touch the real folders. The app passes nothing. It used to read with `try?` and
  fall back to no folders, so one entry that did not decode emptied the app and the next change
  overwrote the file with that. `columnsPerRow` and `itemsPerPage` are clamped on decode to the
  same limits the store uses (`MenuBarFolder.columnRange`, `itemsPerPageRange`): a 0 from a
  hand-edited file made the grid maths divide by zero. `MenuBarFolder.cleanName` is the one rule
  for a folder name, used by create and rename, so a name of spaces is refused. A failed save is
  logged with `NSLog` and shown in the same banner (`saveProblem`) until a save works again. Every
  change to one folder goes through `change(_:syncingMenuBar:_:)`, which finds it, edits it, saves
  and rebuilds the menu bar when the change shows there

### Key patterns

- NSStatusItem + MenuBarPanel, the app's own `NSPanel`, not `NSPopover`
- HSplitView settings window (from imperator-dock-folder)
- Folder icons are Apple's SF Symbols in `FolderIcons` (brand book 7.21): 138 of them in the
  picker's order, drawn by the system as template `NSImage`s. Each symbol's drawn part is measured
  and fitted into the old 24-unit box, so the menu bar sizes look as before. A folder saved with a
  Lucide name reads as the symbol that replaced it (`FolderIcons.formerNames`, applied in
  `MenuBarFolder`'s decoder), and the picker's search finds a symbol by its old name too. A new
  folder starts on the `folder` symbol. `waveform.fileSystemPath.ecg` in `formerNames` is no typing
  error: 1.2.0.0 saved that name, because a search and replace of `.path` had changed the symbol's
- Pasted SVGs are drawn by the system (`NSImage(data:)`), in the menu bar, the sidebar and the settings
  header alike, and the images are cached in `FolderIcons.customCache`. Without the cache a row
  that redrew on hover (rows had a hover state then) decoded the SVG again and flashed; the images
  are shared, so never mutate their `size` or `isTemplate`. One function, `FolderIcons.svgImage`,
  draws them all, and the picker refuses markup the system cannot read. There used to be an SVG
  parser of our own for the preview: it drew 4 of 10 test icons differently from the menu bar and
  crashed on a path that starts without a move, so do not bring it back
- `AppScan` finds the app bundles with string-based contentsOfDirectory (Cryptex-safe for macOS
  Sequoia+). The four standard directories are searched however deep they go, an external drive three
  levels down. The descent guard sits after the `.app` check, so a bundle at the limit is still
  found. `Backups.backupdb` is never descended into: a Time Machine store holds every app of every
  backed-up Mac. Linked folders are followed, since an app folder linked into /Applications is
  legitimate, so the walk remembers how many levels were left when it searched each real folder and
  searches it again only with more left. A ring of links ends that way, and a folder first reached
  through a link far down is still searched in full when the walk comes to it from the top. An app is
  listed once, by its real path. `AppDiscovery` makes the picker's list of it. Anything the scan
  cannot reach is added with the `NSOpenPanel` behind **Choose Apps…** in the picker, and
  `AppDiscovery.adding(_:to:)` puts it in the list: an app chosen while the search still runs is
  there when the search is done, and the chosen file takes the place of a copy the search found,
  because a folder keeps an app by its bundle id. Both used to be lost to the found apps
- **Which drives are scanned**: `VolumeScanSettings` keeps each drive's choice by the volume's UUID
  (`ExternalDrive.id`), so it survives unplugging and renaming the drive, and two drives with one
  name have a switch each, listed with their mount folders. Until 2026-12-22 the choice was kept by
  name, in `excludedVolumeNames`. A drive without a choice of its own still follows that, so never
  drop the key
- **An app that is not where it was** opens from where macOS knows it to be now (`AppLocation.find`,
  through `urlForApplication(withBundleIdentifier:)`), but never from the Trash. If it is nowhere,
  MenuBarManager says so in an alert: the panel has closed by then, so a click that opens nothing
  would otherwise look like a broken app
- **Reordering**: the sidebar folder rows use Apple's own drag to reorder, brand book 7.18:
  `.reorderable()` on the rows' `ForEach` and `.reorderContainer(for: MenuBarFolder.self)` on the
  stack inside the `ScrollView`, enabled once there are two folders. A `List` with `.onMove` runs a
  system drag session on macOS: a translucent snapshot follows the pointer and an insertion line
  marks the target while the rows stay put until the drop. Here the row lifts and the others slide.
  SwiftUI hands over the move once, on the drop, as a `ReorderDifference`; `apply(to:)` in
  ReorderDifference+Apply.swift is Apple's example for a single collection, and the new order is
  written once through `reorderFolders(to:)`. A click that does not move still reaches the row and
  its eye and trash. The Move Up and Move Down accessibility actions move a row one step, with
  `spring(response: 0.32, dampingFraction: 0.8)` as the settle
- **Sidebar row menu**: a right-click offers **Hide from Menu Bar** or **Show in Menu Bar**, **Rename**
  and **Delete Folder**, the same three as a row in imperator-dock-folder, where the first one is the
  Dock (Goran, 2026-12-23). Rename and a double-click on the name open a field in the row (brand book
  19). The row keeps its height while the field is open, or the click that ends the edit would miss
  the button it was on in a row below, and the rows cannot be dragged meanwhile. The field is known by
  the folder's id and starts from the name the store has now
- **App grid**: the detail pane is `AppGridCarousel`, a paged grid and the same file as in
  imperator-dock-folder. What differs is passed in: `customNames` and `removeFrom`. Hold an app for
  380ms, or press **Arrange**, and the grid starts arranging: the icons wiggle and remove badges
  appear. The press that held goes straight on as Apple's drag to reorder, without letting go:
  `.reorderable()` on the icons and `.reorderContainer(for: AppEntry.self)` on the grid, on only
  while arranging, so the icon lifts and the others slide out of its way. The icons carry no SwiftUI
  gesture: one would hold the press, and Apple's drag never starts in a press a gesture holds
  (measured on macOS 27.3). `GridPressNSView`, a local event monitor that never takes the press,
  sees the hold and the page swipe on an icon, and keeps the press's drag events from SwiftUI until
  the hold has started arranging. Every page sits side by side in one `PagedGridLayout`, a custom
  `Layout` in the same file, so the folder is one list to SwiftUI and a move to another page is an
  ordinary move. A drag held within 36pt of a side edge turns the page after 550ms and keeps
  turning, read from `onDropSessionUpdated`. **Done**, Escape or a click anywhere but on an icon or
  its name ends arranging, and a drag there turns the page: only the icon and its name are the app,
  the rest of its cell answers like the gap (Goran, 2026-12-20; before, a click had to land in the
  12pt gap). The cell has no hit shape of its own; the icon and the name record their frames in the
  strip's coordinate space (`ItemFrames`), and `hitApp(at:)` reads them for the tap, the page drag
  and the hold. The gaps are handled on the grid, because the reorder container covers it. A page
  drag is measured on the page, which stands still, never in the strip it moves: measured there it
  shook and followed at half speed. A sheet or alert in front keeps the grid still, because a local
  monitor sees a click before the window turns it away. A dropped app stays on the page on screen
  (`keepOnPage`): in the flat list, a drop in the empty slot after a page's last app reads as before
  the next page's first. The Move Left and Move Right accessibility actions start arranging and move
  an app one step, and the grid follows it to its page. A right-click on an app, or a click with
  Control held, opens a menu with **Rename**, which VoiceOver has as an action too. The menu is an
  `NSMenu` that `GridPressNSView` opens, and that click is the one it takes: from SwiftUI's
  `.contextMenu` the grid's gestures took every first right-click (macOS 27.3, 2026-12-22).
  `comeForwardForTyping()` runs before the name field opens, because a right-click leaves another app
  in front and what is typed would go there. The remove badge is the iOS one,
  `minus.circle.fill` with a dark minus on a light grey disc, top left over the icon's corner at
  `offset(x: -6, y: -6)`. It is not the brand red on purpose: the badge marks an option, not an
  alarm, and a red mark on every icon made the arranging grid read as errors. The wiggle is a
  `TimelineView`, never `repeatForever`: a repeating animation leaks into every change in the same
  transaction and sets the slide into slot wobbling. `GridPaging.swift` holds the rules with no view
  in them, so they are tested on their own: `PageSwipe`, `PageSwipeAccumulator`, `GridMetrics`,
  `keepOnPage`, `rowCount`, `pageCount` and `PageSizes`
- **Drop landing**: `DropLanding` glides a dropped app into its slot in the grid and a dropped
  folder row into its place in the sidebar. On macOS 27.3 SwiftUI's reorder asks AppKit to animate
  the drop (`animatesToDestination` is already true) but leaves the drag image's frame where the
  pointer let go, so the image stood still for 0.3 s over an empty place and the item then jumped
  in. The reorder's move sets `DropLanding.target`, the place's centre in SwiftUI's global space (on
  macOS the window's, from its top left corner with the title bar included, not the hosting
  view's). The grid works it out from its slots; the sidebar from `RowFrames`, each row's frame
  recorded with `onGeometryChange` and frozen when the drag comes in, because the other rows slide
  while it is held. `performDragOperation(_:)` of SwiftUI's private drop view
  (`_PlatformDraggingDestinationView`, found in the app's windows when a drag enters a reorder
  container) is wrapped at runtime to give the image that frame after SwiftUI's own has run; a place
  scrolled out of sight is left alone. This is private API (brand book 7.18): never delete it as
  dead code, and never let anything depend on it. If a later macOS renames the view, nothing is
  wrapped and a drop lands with the jump again
- **Off the main thread** (performance round, 2026-12-20): what waits on the disk or a service runs
  in `@concurrent` functions or tasks, never on main, because `NonisolatedNonsendingByDefault` runs
  a plain `nonisolated async` function on its caller's actor: whether an app is missing
  (`AppPresence`, checked when the folder's apps change, on activation, on mount or unmount and when
  the Mac wakes, an app counting as present until it answers; `onReturn` tells `AppEntry` to drop the
  blank icon of an app that is back), the icons warmed at launch (`AppEntry.warmIcons`), the
  Open at Login status (one observer in `LaunchAtLogin`, plus one read when a switch appears), the
  picker's scan (awaited from `.task`, so closing the sheet cancels it) and the drive list. Each was
  checked with a probe of `Thread.isMainThread`. Every image drawn in code is made in a `nonisolated`
  function (`ResetIcon.make`, `FolderIcons.fitted`): AppKit
  calls a drawing handler on whatever thread draws the image, and one made in main actor code traps
  off main (brandbook 7.21)
- **Panel redraws**: the panel's hover is each `PanelAppCell`'s own state, and a swipe's offset is
  read only by `PageStrip`, both through `PanelPager`. A hover sweep over three icons, four passes,
  drew 198 cells with the hover and the offset on the panel and 18 after. The settings window's
  content is dropped when it closes, so its monitors go with it, and the arranging Escape monitor
  answers only its own window. `AppEntry ==` and `MenuBarFolder ==` compare the id alone, so a view
  that receives them must not be made equatable on them: SwiftUI would keep a renamed app or folder
  on screen under its old name. That is why `PanelAppCell` takes the name apart from the app
- **Sideways swipe**: three ways in, because a panel has to answer a trackpad, a mouse wheel and a
  click-drag. A trackpad reports a gesture, so a page turn is a horizontal swipe, one per gesture,
  with the momentum tail ignored and vertical scrolling left alone. A plain wheel reports no phase,
  no momentum and usually no horizontal axis at all, so held to the trackpad rules it could never
  turn a page and the accumulator would never reset; `PageSwipeAccumulator` splits on the phase
  fields and gives the wheel its own path: one notch on whichever axis moves turns a page (Goran,
  2026-12-22), and a fast spin turns one page until it pauses for 0.25s. Precise deltas do not make
  a trackpad: wheel smoothers and remote desktops send them with no phase. Click-drag is a
  `DragGesture(minimumDistance: 0)` on the panel's cells and on the grid behind them, which turns
  into a swipe past 6pt of travel; the settings grid takes its drags as App grid above says. In the
  panel both are measured in `PanelPager.space`, which stands still. How far the pages follow and
  when a released swipe turns one is `PageSwipe`, the same for the panel and the grid, and so is the
  spring of the turn (`AppGridCarousel.pageTurn`). The cells are
  deliberately not `Button`s: a button fires on mouse-up wherever the pointer has been, so a swipe
  begun on an icon launched that app when it was released
- **Where the scroll comes from**: one route for both. The settings window's grid and the menu bar
  panel use `ScrollWheelOverlay`, an `NSViewRepresentable` whose view installs a local `.scrollWheel`
  monitor and only asks whether the pointer is over its own bounds; it returns nil from `hitTest` so
  it never takes a click. Overriding `scrollWheel(with:)` behind the grid instead only ever saw
  scrolls in the gaps between icons. The panel opens with the app active (`show(from:)`, then
  `NSApp.activate(ignoringOtherApps: true)`, brand book 6.1), so the monitor sees its scrolls too,
  and a trackpad or wheel scroll anywhere on the panel turns the page. The panel has no scroll
  override of its own
- **Icon size**: `MenuBarFolder.menuBarIconSize`, one of `iconSizes` (every size from 12 to 22,
  largest first), default 18 (`defaultIconSize`), `decodeIfPresent` and reset to 18 on decode if it
  is not an offered size. It sizes the menu bar glyph
  only. The settings bar tries three spacings through `ViewThatFits` and the detail pane has a
  `minWidth` of 500, so the row never clips; the page preview sits at the right edge
- **Per page**: `MenuBarFolder.itemsPerPage`, default 9, `decodeIfPresent` so folders.json written
  before 1.1.4 still reads. The menu offers `PageSizes.table`, only sizes that fill whole rows at
  the folder's Per row, plus the saved size when the table does not have it: it stays until it is
  changed. A new Per row takes the nearest size (`FolderStore.updateColumns`). The panel's height
  comes from `min(appCount, itemsPerPage)` rows, not from the app count, so a folder of forty apps
  opens the same size as one of nine. There is no grid height cap and no scroll view inside a page:
  a page is exactly its slots, so a cap would hide rows with no way to reach them, and a scroll view
  would swallow the vertical half of every gesture. `MenuBarManager` fits the page to the room under
  the menu bar instead: `roomBelowMenuBar(for:)` measures from the status item window's bottom edge
  to the bottom of the visible screen, less an 8pt margin, and when the page shape needs more than
  that, a page holds fewer apps and the folder gets more pages
- **Update checker**: `UpdateChecker`, an `@Observable` singleton started from
  `applicationDidFinishLaunching`, the same file as in imperator-dock-folder. It is the app's only
  network traffic and it is deliberate, so do not remove it as network code nobody asked for and do
  not widen what it sends. Once a day it makes one `GET` to
  `https://api.github.com/repos/goranimperator/imperator-menubarfolders/releases/latest` and sends
  `Imperator-MenuBarFolders/<version>` as the User-Agent, which GitHub requires. `URLSession` adds the
  user's preferred languages (`Accept-Language`), and the README says so. Name and
  slug come from `AppIdentity`. The slug is the GitHub name, not the checkout directory (`imperator-menubarfolders` against
  `imperator-menu-bar-folders`). Rules it keeps: on by default with a switch, and **Check Now** runs
  even with the switch off; the notification permission is asked only when there is an update to
  report, never at launch; one notification per version, stored as `notifiedUpdateVersion`; a link
  opens only for `https://github.com`, because it comes from a network response; versions compare
  numerically per component, never as strings; only a successful check counts toward the day, so an
  hourly tick retries a failure and catches a Mac that slept through the mark. It never installs:
  the app is not notarized, so an update meets Gatekeeper like the first install and the README says
  to run `xattr` again. Sparkle was decided against on 2026-11-07: it breaks the no-third-party
  rule and needs an EdDSA key per app. Overwriting a release makes `releases/latest` briefly answer
  404 or the previous tag, which the checker treats as a failed check. A found update lives in
  `available`, apart from `status`: Check Now sets `.checking` and a failed re-check sets `.failed`,
  and when the update lived inside `status` either one threw a known update away. Only a successful
  check changes it, and switching the check off clears it, with the time of the last check: that time
  used to stay, so switching the check on again asked nothing until the day had passed. It is saved
  as `availableUpdate`, because the check runs once a day and the notification comes once per
  version, so after a restart nothing else said it; at launch it is dropped if it is no longer newer
  than the running version. The hourly tick exists only while the
  switch is on (`refreshSchedule()`). A version is recorded as notified once the user has answered
  the permission question, granted or not, so a denial is not asked again every day; a thrown error
  is not an answer and records nothing. `generation` is bumped when the switch goes off, and a
  check that comes back under an older one is discarded, so a request already in flight cannot
  republish the update row or post a notification after the switch was turned off. If it is turned
  back on meanwhile, the discarded check starts the one the restart asked for: the restart found one
  already running and did nothing. A tag that does
  not parse, like `1.2.x`, is never offered, and a `-` or `+` label is not a component. Outside a
  `.app` bundle `UNUserNotificationCenter.current()` raises, so `canNotify` guards every use of it:
  `swift run` still launches and still checks, it just cannot post. To see a notification, test the
  built bundle
- MenuBarManager: the menu bar items belong to positions, not to folders. `slots` holds them in
  creation order, which is the order macOS lays them out in, and position i shows the i-th visible
  folder, so dragging the sidebar rows moves the icons now. It used to keep one item per folder for
  good, so a reorder changed nothing until the next launch created the items in the new order.
  Hiding or deleting a folder gives up its position, a new folder takes a new one after the others,
  and a panel whose position now shows a different folder is closed. A panel that closes itself
  (Escape, an outside click) removes itself from `popovers`, comparing by identity so a newer panel
  for the same folder is not dropped. `objc_setAssociatedObject` carries the folder id on the button
  for click routing. The button's accessibility label is the folder's name: the tooltip alone reaches
  VoiceOver as help. macOS puts a new item to the left of the earlier ones, so the first folder is
  the rightmost icon; that is the platform's order and the sidebar order follows it
- Panel height calculated mathematically per folder (columns × rows) and handed to the panel through
  `contentHeight`, because a SwiftUI fitting size a point short opens the panel clipped. The body is
  built from the same constants, and `FolderPopoverView.itemsPerPage(_:appCount:columns:room:)`
  counts the page dots' row when it fits a page to the room
- Never go back to `NSPopover`. It draws neither the shape nor the corner macOS puts on a menu bar
  panel, and exposes no radius to set. `MenuBarPanel.swift` is brand book 6.1's class: a 16.75pt
  `.continuous` corner, the corner of macOS 27.3's own menu bar panels, and its top edge on the menu
  bar's bottom edge, the status item window's `frame.minY`. It opens with `show(from:)`, then
  `NSApp.activate(ignoringOtherApps: true)` and `panel.makeKey()`
- `MenuBarPanel` owns dismissal: its own global mouse-down monitor, a local mouse-down monitor that
  closes it on a click in another of the app's own windows (the settings window, say), and a local
  keyDown monitor for Escape, an observer that closes it when the app resigns active (Cmd-Tab,
  another app in front; `hidesOnDeactivate` is false, so a panel AppKit hid never keeps its
  monitors), plus `onClose` so the owner can clear `activePopoverID`. MenuBarManager writes none of
  that by hand, and has no monitor code of its own. The resign close skips only while the mouse
  button is down over the status item, because a click on the item resigns the app before the
  item's action arrives
- Outside is decided from `NSEvent.mouseLocation`, never from the monitor having fired. A global
  monitor is documented to see only other apps' events, but the first click into an inactive
  `.accessory` app reaches it too, so closing on every event shut the panel before the click landed
  on the control under the cursor. The status item's own window is excluded as well, or the panel
  closes a moment before `statusItemClicked` runs and the toggle reopens it
- No arrow and no open or close animation. macOS 27's own menu bar panels have neither
- Zero status items plus no dock icon would leave the app unreachable, so the settings window opens
  whenever `FolderStore.hasVisibleFolder` is false: after deleting the last folder, after hiding the
  last visible one and at launch. Opening the app again always shows it
  (`applicationShouldHandleReopen`), which also helps when the menu bar has no room for the icons

### Data flow

MenuBarManager creates one NSStatusItem per folder → click shows a MenuBarPanel hosting FolderPopoverView → app click launches via NSWorkspace. FolderStore publishes changes → MenuBarManager.syncStatusItems() rebuilds status bar.

## Structure

```
imperator.mk              # `make release`, shared by every Imperator app, generated from the brand book
Tests/MenuBarFoldersTests # Swift Testing, run with `make test`
release-notes.md          # The GitHub release notes, written before each release
GATES.md                  # The gate ledger of the 2026-12-20 brand book pass and performance round
Sources/MenuBarFolders/
  main.swift              # App bootstrap (.accessory), forced dark mode + red accent
  AppDelegate.swift       # Lifecycle, settings window, app menu with Cmd+Q
  AppColors.swift         # Centralized brand color (AppColors.brand)
  AppIdentity.swift       # The app's name and GitHub slug, read by the files shared with DockFolders
  Models/                 # MenuBarFolder, AppEntry (Codable)
  Services/               # FolderStore, FolderFile, MenuBarManager, MenuBarPanel, AppScan, AppDiscovery, VolumeScanSettings, Array+Merging, AppPresence, AppLocation, GridPaging, UpdateChecker, LaunchAtLogin, FolderIcons
  Views/                  # ContentView, FolderList/Detail, AppGridCarousel, AppPicker, IconPicker, Popover, LaunchAtLoginToggle, LabelledPicker, GridPreview, SearchField, PageDots, AppCountText, SidebarSettings, SidebarActionLabel, BrandSwitch, PressedButtonStyle, ResetIcon, ReorderDifference+Apply, DropLanding, ClickAwayEndsEditing, UpdateCheckerView, AboutPanel
```

### Shared with imperator-dock-folder

Goran decided on 2026-12-22 that what the two apps have in common is written once and used by both.
A file whose first line says so is the same file in both repos: change it in one, copy it to the
other unchanged, and tell the other repo's session. What differs is a parameter or is in
`AppIdentity.swift`. The tests for these files are shared too. `DropLanding.swift` carries no such
line: it is the brand book's file, byte for byte, and so is `MenuBarPanel.swift`. The book's check
stops on any difference, so a fix to either goes into the book first. The DockFolders tests are built
together with the code, so a shared test imports the module only `#if canImport(MenuBarFolders)`.
The settings are laid out differently on purpose (brand book 6.4): the sidebar accordion stays here.

## Brand Book

This app follows the Imperator brand book at `~/Code/imperator/imperator-apps-brandbook/BRANDBOOK.md`.

Key rules:
- **Colors**: Always use `AppColors.brand`, never inline `Color(red: 0xa0/255, ...)` or bare `Color.accentColor`
- **Dark mode**: Forced via `NSApp.appearance = NSAppearance(named: .darkAqua)` in main.swift
- **Accent override**: `UserDefaults.standard.set(0, forKey: "AppleAccentColor")` in main.swift
- **PressedButtonStyle**: brand book 7.1, defined in PressedButtonStyle.swift. Full opacity at
  rest, 0.7 only while the mouse button is down, nothing on hover. The panel footer's Settings,
  About and Quit, Add Folder, the Settings accordion header, the sidebar's eye and trash, Check Now
  and Download, and the About link all use it
- **No hover state**: no hover fill, tint, opacity change or animation anywhere, except the app
  icons of the panel's grid, which scale to 1.06 and bring their label from 0.7 to 1.0 (brand book
  7.16). The detail header's folder icon button has no hover fill: its tile says it can be clicked
- **Drag grip**: `DragGrip.swift`, two columns of three dots at the left of each sidebar folder row.
  It carries no colour of its own; the caller sets `foregroundStyle`. The sizes are half-points on
  purpose, for the reason in `DragGrip.swift`; brand book 7.18 carries the grip for the other
  Imperator apps
- **Sidebar rows**: ported from imperator-dock-folder. The selected row's grey fill,
  `AppColors.tileFill`, rides on the padded content through
  `.background(RoundedRectangle(cornerRadius: 6))`; it is never brand red with white text. There is
  no `List` any more, so there is no row box either: the outer padding is the plain `gap` on both
  sides and `boxInsetLeading` / `boxInsetTrailing` are gone with it. The folder name sits above the
  app count in one `VStack(alignment: .leading, spacing: 2)`: the name 13pt `.primary`, the count
  11pt regular `.secondary`, and the glyph and grip `.secondary` too. The eye and trash are always
  shown, 13pt `.secondary` in `PressedButtonStyle`, and nothing in the row changes under the pointer.
  The window opens on the first folder with that row marked, unless a panel asked for another one
- **Detail pane**: two rows of chrome over the grid, the shape imperator-dock-folder uses. The
  header carries the folder icon button, the name, then Arrange (or Done) and Add Apps; the bar under it
  carries Icon, Per row, Per page and the dot-matrix page preview. One constant,
  `FolderDetailView.paneInset`, insets both, so everything lines up down each edge
- **External drives**: `ExternalDrivesView` is the first row inside the Settings accordion, with the
  other settings. The master switch is **Scan drives for apps**; one row per mounted drive follows,
  indented 12pt, and the list refreshes on `NSWorkspace.didMountNotification` and
  `didUnmountNotification`. Each drive's switch reads "scan this drive". Every switch in the sidebar
  is a `BrandSwitch`: see Sidebar switches below for how it is scaled onto the margin
- **Hidden folders**: `MenuBarFolder.isHidden`. `syncStatusItems` filters on it, so a hidden folder
  keeps its apps and its settings row but owns no status item. Hiding the last visible folder
  reopens the settings window, the same guard deleting the last folder uses
- **Settings accordion**: `SidebarSettingsView` folds Scan drives for apps, Open at Login and Check
  for updates, in that order (brand book 6.4: the app's own setting, then Open at Login, then
  updates last), under one `gear` + "Settings" header at the bottom of the sidebar, under Add
  Folder. They are set once and left alone, and together they took more of the sidebar than the
  folder list above them. The header copies the Add Folder row: 13pt label, 20pt margin, no hover
  (both are in `PressedButtonStyle`), and both are built from `SidebarActionLabel`. SF Symbols are
  not one width, `gear` and Add Folder's `folder.badge.plus` differ at the same point size, so
  with natural-size glyphs the two titles would start apart. The label scales every icon into one 15pt square and puts one 6pt gap after
  it, so the titles share a left edge by construction; add any new sidebar action row with it
  - It always starts closed. The open state is plain `@State`, not saved, because a saved one put
    it back open on every launch after it was folded open once
  - It opens and closes with no animation, in a transaction with `disablesAnimations`
  - A closed accordion would hide the one thing that has to be seen, so the header carries a white
    dot (`Color.primary`) while `UpdateChecker.available` is set
  - The spacing is imperator-dock-folder's, number for number, and the container owns it, not the
    rows: 10 above the header, 16 below it while open (10 shut), 12 between options, 12 under the
    last, 20 at the edges. Check for updates has two lines, and its status line sits the same 12
    under the switch, not DockFolders' 3 between a title and its fine print, so the two read as two
    rows of one list. A waiting update gets a third line for Download and Check Now: beside the
    text they cut it short at the sidebar's usual width. A row that pads itself cannot be told apart
    from the gap between rows. The switch claims a 24pt box in layout whatever
    it draws, which made every gap look twice as big, so each row that holds a switch is held to
    16pt with `.frame(height: 16)`
  - No dividers between the rows: with one above and below each, every setting sat in its own
    bordered band. Check for updates is last, after Open at Login
- **Sidebar switches**: `BrandSwitch` is the one definition, used by Scan drives (and each drive),
  Open at Login and Check for updates in the sidebar. It is the last thing in its row, so it is
  scaled from the side that faces the margin, `scaleEffect(0.55, anchor: .trailing)`, which puts the
  drawn edge on the margin with no negative padding. The macOS 27 switch keeps a 54x24pt layout box
  whatever it draws, so the row that holds it is `.frame(height: 16)` and the switch carries no
  frame. The panel footer's Open at Login is not a `BrandSwitch`: it sits after its label, so it is
  scaled with `anchor: .leading`, 8pt from the label as drawn. The update buttons, Check Now and
  Download, are plain text in `PressedButtonStyle` rather than stock `Button`s, because the forced
  accent would make a stock button's label red
- **Open at Login**: brand book §7.2, Services/LaunchAtLogin.swift. `LaunchAtLogin` is one shared
  `@Observable` value for the whole app, read from `SMAppService.mainApp.status` off the main thread
  whenever a switch shows: when the view appears, and through one app-wide observer when the app
  becomes active, because the sidebar copy lives as long as the settings window and System
  Settings can change the login item meanwhile. Each read takes a ticket, so a read started before
  a click cannot land after it and turn the switch back. Both
  switches read it: `LaunchAtLoginToggle` in the panel footer, the label and the switch side by
  side on the left beside Settings, About and Quit, and `LaunchAtLoginRow` in the sidebar, the
  label left and a `BrandSwitch` at the row's end like every other row there. A click registers in
  the binding's setter, `set(_:)`, never an `onChange`: an `onChange` would answer the re-read by
  calling register() again. `set(_:)` then reads the status back, so the switch shows what macOS
  did, logs what macOS answered when it said no, and a login item that needs approval opens Login
  Items in System Settings. Neither switch
  carries a fixed frame or a cursor modifier: on macOS 27 it claims 54x24pt in layout and
  `scaleEffect` shrinks only the drawing, so each row is `.frame(height: 16)`
- **Panel header**: the folder's own menu bar glyph at 16pt via `folderStatusIcon`, rendered as a
  template so it takes `.primary`, then the folder name in `.headline`, `spacing: 8`, H16 V12. Same
  shape as imperator-widget-clock's header. Do not use `folderPreviewIcon` here: it bakes in white
- **Panel footer**: `HStack(spacing: 12)`. About closes the panel before opening the About window
- **Panel width**: floored at the brand book's 340, which every other Imperator menu bar panel uses.
  At 300 the footer truncated "Open at Login"
- **Panel surface**: `MenuBarPanel` lays down `NSVisualEffectView` with `.popover` material and
  rounds itself; the SwiftUI content paints `AppColors.popoverBackground`, brand book 6.1's
  `.black.opacity(0.15)`, over it. Nothing in the content clips or rounds a second time
- **About panel**: brand book §10, `NSPanel` 300x260pt, computed `© 1986-<year>` line, in
  AboutPanel.swift. No `backgroundColor`, only `darkAqua`, same as imperator-widget-clock.
  `hidesOnDeactivate = false` is required: an NSPanel hides itself when the app deactivates, and an
  .accessory app deactivates on the first click anywhere else
- **Main-actor**: AppDelegate is `@MainActor`; main.swift builds it with `MainActor.assumeIsolated`
- **Hover cursor**: never change it. Clickable non-button elements keep the macOS default arrow, the same as the rest of the system
- **Cryptex symlinks**: AppScan uses string-based `contentsOfDirectory(atPath:)` + `resolvingSymlinksInPath()` (§22)
- **SPM note**: Asset catalogs don't compile in SPM, so there is no asset catalog in this repo. The
  red accent comes from the UserDefaults override, and menu bar icons are SF Symbols, or a pasted
  SVG, drawn by the system

## Conventions

- `defaultIsolation(MainActor.self)` makes @MainActor the default; only `nonisolated` and
  `@concurrent` are worth writing. `AppScan`, `AppDiscovery`, `VolumeScanSettings`, `ExternalDrive` and
  `DiscoveredApp` are `nonisolated` because the picker's scan and the drive list run off the main
  actor, in the `@concurrent` `scanInstalledApps()` and `ExternalDrive.mounted()`. The picker awaits its scan
  straight from `.task`, so closing the picker cancels it. `MenuBarPanel` has an `isolated deinit`, so its
  `stopMonitoring()` stays on the main actor with the monitors it removes
- `NSLog` gets a literal format and its values as `%@`. An error names its file as a URL, and the
  `%20S` in "Application%20Support" is a format code. `LogLineTests` reads every source for it
- English only in filenames, comments, UI strings, and file content
- Commit messages in English
- No new libraries/patterns without checking existing codebase first
