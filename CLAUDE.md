# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build

```bash
make install
```

Builds release with SPM, bundles as .app, codesigns with the self-signed `Imperator Dev` identity,
installs to /Applications, and launches. `make install` already kills the running instance first.
Other targets: `make run`, `make clean`.

The build passes `-platform_version macos 14.0 $(SDK_VERSION)` to the linker. AppKit picks the
generation of a control from the `sdk` field in `LC_BUILD_VERSION`, and SwiftPM stamps that from
`platforms:` rather than the SDK it built against, so without the flag the binary reports `sdk 14.0`
and draws macOS 14 era switches. Never raise `platforms:` to fix this: that makes the new value the
minimum and the repo is public with a macOS 14 promise. Verify with:
`otool -l "build/Imperator MenuBarFolders.app/Contents/MacOS/MenuBarFolders" | awk '/LC_BUILD_VERSION/,/^$/'`

Signing must use a stable identity, not ad-hoc. The login item registration is keyed to the bundle's
designated requirement, and ad-hoc signing mints a new cdhash per build, so every update would look
like a different app and drop the registration. Override only for throwaway builds:
`make build CODESIGN_IDENTITY=-`

## Release

```bash
make dist VERSION=1.0.0
```

Builds a zip in `dist/`. Touches nothing in git or on the remote.

```bash
make release VERSION=1.0.0
```

Bumps `Resources/Info.plist`, commits, tags `v1.0.0`, pushes, and publishes a GitHub release with
the zip attached. Needs `gh` and a clean working tree. `CFBundleVersion` comes from
`git rev-list --count HEAD` and is never hand-edited. `release` stamps that count plus one
(`RELEASE_BUILD_NUMBER`), because the Release commit it is about to make is the one that gets
tagged. It used to stamp the count as it stood, so every release was one behind its own tag.
Full checklist:
`~/.claude/skills/imperator-release/SKILL.md`.

## Architecture

- **SPM** (Package.swift): swift-tools-version 6.4 with `swiftLanguageMode(.v6)`,
  `defaultIsolation(MainActor.self)` and `NonisolatedNonsendingByDefault`, deployment target macOS 14.
  Everything is `@MainActor` unless it says `nonisolated`, and the compiler rejects data races rather
  than warning about them
- **LSUIElement**: menu bar only, no dock icon
- **MVVM**: FolderStore (`@Observable`) → Views, read with `@Environment(FolderStore.self)`
- **Persistence**: `~/Library/Application Support/MenuBarFolders/folders.json`, read by
  `FolderFile.load`. Each folder is decoded on its own, so one bad entry costs one folder and not
  all of them. Whenever anything could not be read, the file is first copied byte for byte to
  `folders.unreadable-<unix time>.json` beside it, unless a copy of exactly those bytes is already
  there (the name carries the time, so without that check a damaged file that was never saved gained
  a copy on every launch), and AppDelegate says so at launch with a Show Copy button. A file with a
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
  logged with `NSLog`, not swallowed

### Key patterns

- NSStatusItem + MenuBarPanel, the app's own `NSPanel`, not `NSPopover`
- HSplitView settings window (from imperator-dock-folder)
- Lucide icons as SVG element strings → SVGRenderer → NSImage with isTemplate=true
- Pasted SVGs are drawn by the system (`NSImage(data:)`), in the menu bar, the sidebar and the settings
  header alike, and the images are cached in `LucideIcons.customCache`. Without the cache a row
  that redraws on hover decoded the SVG again and flashed; the images are shared, so never mutate
  their `size` or `isTemplate`
- AppDiscovery scans with string-based contentsOfDirectory (Cryptex-safe for macOS Sequoia+) and
  carries a depth budget: `nil` for the four standard directories, `3` for a mounted external drive.
  The descent guard sits after the `.app` check, so a bundle at the limit is still collected.
  `Backups.backupdb` is never descended into: a Time Machine store holds every app of every
  backed-up Mac. `VolumeScanSettings` lives in the same file and keys exclusions by volume name, not
  mount path, so the choice survives unplugging the disk. A symlinked folder is followed once:
  `fileExists` follows links, so one pointing back up the tree was walked again until the path got
  too long, and skipping every symlinked folder hid the legitimate ones, an app folder linked into
  /Applications. `collectApps` carries a `visited` set of real paths, so each folder is walked once
  whatever links lead to it, including a ring that goes through siblings. A symlinked `.app`, like
  Safari in the Cryptex, is collected as before, because the `.app` check comes first. Anything the scan cannot reach is added with the `NSOpenPanel` behind
  **Choose App…** in the picker
- **Reordering**: the sidebar folder rows position themselves by hand inside a `ScrollView` and
  reorder with a plain `DragGesture`, ported from imperator-dock-folder 1.0.8. A `List` with
  `.onMove` runs a system drag session on macOS: a translucent snapshot follows the pointer and an
  insertion line marks the target while the rows stay put until the drop. Here the row lifts and the
  others slide. This departs from brand book 7.18 on purpose. An `order` array of ids gives each row
  its slot, a `lifted` struct holds the pointer position and the grab offset, `rowPitch` is measured
  off a rendered row with `onGeometryChange`, `spring(response: 0.32, dampingFraction: 0.8)` is the
  settle, `.levelChange` haptics fire on lift and `.alignment` on each slot change, and the drop
  writes once through `reorderFolders(to:)`. `minimumDistance: 3` on a `simultaneousGesture` keeps
  taps and the row buttons working. No auto-scroll past the visible rows
- **App grid**: the detail pane is `AppGridCarousel`, a paged grid ported from the same release.
  Hold an app for 380ms, or press **Arrange**, and the grid starts arranging: the icons wiggle,
  remove badges appear, the held icon lifts and the others slide out of its way, and resting it
  within 36pt of a side edge for 550ms turns the page and keeps turning. **Done**, Escape or a click
  on empty grid space ends it. The remove badge is imperator-dock-folder's, identical: the iOS
  one, `minus.circle.fill` with a dark minus on a light grey disc, top left over the icon's corner
  at `offset(x: -6, y: -6)`. It is not the brand red on purpose: the badge marks an option, not an
  alarm, and a red mark on every icon made the arranging grid read as errors. It was a red X at
  the top right until 1.1.4, ported from DockFolders 1.0.8 before it changed. The wiggle is a
  `TimelineView`, never `repeatForever`: a repeating animation leaks into every change in the same
  transaction and sets the slide into slot wobbling.
  `GridPaging.swift` holds the parts with no view in them, `GridMetrics`, `pageCount` and
  `PageSwipeAccumulator`, so the arithmetic can be compiled and exercised on its own
- **Sideways swipe**: three ways in, because a panel has to answer a trackpad, a mouse wheel and a
  click-drag. A trackpad reports a gesture, so a page turn is a horizontal swipe, one per gesture,
  with the momentum tail ignored and vertical scrolling left alone. A plain wheel reports no phase,
  no momentum and usually no horizontal axis at all, so held to the trackpad rules it could never
  turn a page and the accumulator would never reset; `PageSwipeAccumulator` splits on
  `hasPreciseScrollingDeltas` plus the phase fields and gives the wheel its own path: whichever axis
  moves, two detents, reset after a 0.25s pause. Click-drag is a `DragGesture(minimumDistance: 0)`
  on the cells and on the grid behind them, which turns into a swipe past 6pt of travel. The cells
  are deliberately not `Button`s: a button fires on mouse-up wherever the pointer has been, so a
  swipe begun on an icon launched that app when it was released
- **Where the scroll comes from**: two routes, because event delivery differs. The settings window
  uses `ScrollWheelOverlay`, an `NSViewRepresentable` whose view installs a local `.scrollWheel`
  monitor and only asks whether the pointer is over its own bounds; it returns nil from `hitTest` so
  it never takes a click. Overriding `scrollWheel(with:)` behind the grid instead only ever saw
  scrolls in the gaps between icons. The menu bar panel cannot use a monitor at all: it is a
  `.nonactivatingPanel`, so the app is not frontmost while it is open. It overrides
  `scrollWheel(with:)` on the window and feeds `PanelScrollRelay`
- **Icon size**: `MenuBarFolder.menuBarIconSize`, one of `iconSizes` (18, 16, 15, 14, 12), default 18,
  `decodeIfPresent` and reset to 18 on decode if it is not an offered size. It sizes the menu bar glyph
  only. The settings bar tries three spacings through `ViewThatFits` and the detail pane has a
  `minWidth` of 500, so the row never clips; the page preview sits at the right edge
- **Per page**: `MenuBarFolder.itemsPerPage`, default 9, `decodeIfPresent` so folders.json written
  before 1.1.4 still reads. The panel's height comes from `min(appCount, itemsPerPage)` rows, not
  from the app count, so a folder of forty apps opens the same size as one of nine. There is no
  grid height cap and no scroll view inside a page: a page is exactly its slots, so a cap would hide
  rows with no way to reach them, and a scroll view would swallow the vertical half of every
  gesture. `MenuBarPanel.show` clamps the finished panel to what is below the menu bar instead
- **Update checker**: `UpdateChecker`, an `@Observable` singleton started from
  `applicationDidFinishLaunching`, ported from imperator-dock-folder 1.0.10. It is the app's only
  network traffic and it is deliberate, so do not remove it as network code nobody asked for and do
  not widen what it sends. Once a day it makes one `GET` to
  `https://api.github.com/repos/goranimperator/imperator-menubarfolders/releases/latest` and sends
  nothing but `Imperator-MenuBarFolders/<version>` as the User-Agent, which GitHub requires. The slug
  is the GitHub name, not the checkout directory (`imperator-menubarfolders` against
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
  check changes it, and switching the check off clears it. The hourly tick exists only while the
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
  for click routing. macOS puts a new item to the left of the earlier ones, so the first folder is
  the rightmost icon; that is the platform's order and the sidebar order follows it
- Panel height calculated mathematically per folder (columns × rows) and handed to the panel through
  `contentHeight`, because a SwiftUI fitting size a point short opens the panel clipped
- Never go back to `NSPopover`. It draws neither the shape nor the corner macOS puts on a menu bar
  panel, and exposes no radius to set. `MenuBarPanel.swift` carries the measurements and the reason
  its constant sits higher than the corner it draws; read them there rather than restating them
- `MenuBarPanel` owns dismissal: its own global mouse-down monitor and a local keyDown monitor for
  Escape, plus `onClose` so the owner can clear `activePopoverID`. MenuBarManager writes none of
  that by hand, and has no monitor code of its own
- Outside is decided from `NSEvent.mouseLocation`, never from the monitor having fired. A global
  monitor is documented to see only other apps' events, but the first click into an inactive
  `.accessory` app reaches it too, so closing on every event shut the panel before the click landed
  on the control under the cursor. The status item's own window is excluded as well, or the panel
  closes a moment before `statusItemClicked` runs and the toggle reopens it
- No arrow and no open or close animation. macOS 27's own menu bar panels have neither
- Deleting the last folder reopens the settings window, because zero status items plus no dock icon would
  otherwise leave the app unreachable

### Data flow

MenuBarManager creates one NSStatusItem per folder → click shows a MenuBarPanel hosting FolderPopoverView → app click launches via NSWorkspace. FolderStore publishes changes → MenuBarManager.syncStatusItems() rebuilds status bar.

## Structure

```
Sources/MenuBarFolders/
  main.swift              # App bootstrap (.accessory), forced dark mode + red accent
  AppDelegate.swift       # Lifecycle, settings window, app menu with Cmd+Q
  AppColors.swift         # Centralized brand color (AppColors.brand)
  Models/                 # MenuBarFolder, AppEntry (Codable)
  Services/               # FolderStore, FolderFile, MenuBarManager, MenuBarPanel, AppDiscovery, GridPaging, UpdateChecker, LucideIcons, SVGRenderer
  Views/                  # ContentView, FolderList/Detail, AppGridCarousel, AppPicker, IconPicker, Popover, LaunchAtLoginToggle, SidebarSettings, SidebarActionLabel, BrandSwitch, UpdateCheckerView, AboutPanel
```

## Brand Book

This app follows the Imperator brand book at `~/Code/imperator/imperator-apps-brandbook/BRANDBOOK.md`.

Key rules:
- **Colors**: Always use `AppColors.brand`, never inline `Color(red: 0xa0/255, ...)` or bare `Color.accentColor`
- **Dark mode**: Forced via `NSApp.appearance = NSAppearance(named: .darkAqua)` in main.swift
- **Accent override**: `UserDefaults.standard.set(0, forKey: "AppleAccentColor")` in main.swift
- **HoverButton**: opacity 0.45 to 1.0, .easeInOut(0.2), defined in FolderPopoverView.swift
- **Hover fill**: a hoverable surface that is not a HoverButton fills with
  `AppColors.brand.opacity(0.1)` behind its own resting background, `.easeInOut(0.2)`, the same
  value the rows in imperator-menu-bar-default-browser use
- **Drag grip**: `DragGrip.swift`, two columns of three dots at the left of a reorderable row, shared
  by the sidebar and the app list. It carries no colour of its own; the caller sets
  `foregroundStyle`. The sizes are half-points on purpose: see `DRAG-GRIP.md`, written to be handed
  to the other Imperator apps
- **Sidebar rows**: ported from imperator-dock-folder. The brand fill rides on the padded content
  through `.background(RoundedRectangle(cornerRadius: 6))`. There is no `List` any more, so there is
  no row box either: the outer padding is the plain `gap` on both sides and `boxInsetLeading` /
  `boxInsetTrailing` are gone with it. The folder name sits above the app count in one
  `VStack(alignment: .leading, spacing: 2)`. The trailing `HStack` takes `spacing: isHovered ?
  itemGap : 0`, so at rest the eye is the last thing in the row and lands on the margin instead of
  holding open the gap where the hidden trash would be
- **Detail pane**: two rows of chrome over the grid, the shape imperator-dock-folder uses. The
  header carries the folder icon button, the name, then Arrange (or Done) and Add Apps; the bar under it
  carries Icon, Per row, Per page and the dot-matrix page preview. One constant,
  `FolderDetailView.paneInset`, insets both, so everything lines up down each edge
- **External drives**: `ExternalDrivesView` is the first row inside the Settings accordion, with
  the other settings. The master switch is **Scan drives for apps**; one row per mounted drive
  follows, indented 12pt, and the list refreshes on `NSWorkspace.didMountNotification` and
  `didUnmountNotification`. The per-drive switch reads as "scan this drive", so it is the inverse of
  the stored exclusion. Every switch in the sidebar is a `BrandSwitch`: see Sidebar switches below
  for the side bearing it carries
- **Hidden folders**: `MenuBarFolder.isHidden`. `syncStatusItems` filters on it, so a hidden folder
  keeps its apps and its settings row but owns no status item. Hiding the last visible folder
  reopens the settings window, the same guard deleting the last folder uses
- **Settings accordion**: `SidebarSettingsView` folds Scan drives for apps, Check for updates and
  Open at Login under one `gear` + "Settings" header at the bottom of the sidebar, under Add
  Folder. They are set once and left alone, and together they took more of the sidebar than the
  folder list above them. The header copies the Add Folder row: 13pt label, 20pt margin, hover from
  0.7 to 1.0, and both are built from `SidebarActionLabel`. SF Symbols are not one width, `gear` is
  wider than `plus.circle.fill` at the same point size, so with natural-size glyphs the two titles
  started 2pt apart. The label scales every icon into one 15pt square and puts one 6pt gap after
  it, so the titles share a left edge by construction; add any new sidebar action row with it
  - It always starts closed. The open state is plain `@State`, not saved, because a saved one put
    it back open on every launch after it was folded open once
  - It opens and closes with no animation, in a transaction with `disablesAnimations`. Only the
    header's hover fade is animated, the same as Add Folder
  - A closed accordion would hide the one thing that has to be seen, so the header carries a brand
    dot while `UpdateChecker.available` is set
  - The spacing is imperator-dock-folder's, number for number, and the container owns it, not the
    rows: 10 above the header, 16 below it while open (10 shut), 12 between options, 12 under the
    last, 20 at the edges. Check for updates has two lines, and its status line sits the same 12
    under the switch, not DockFolders' 3 between a title and its fine print, so the two read as two
    rows of one list. A row that pads itself cannot be told apart from the gap between rows. The switch claims a 24pt box in layout whatever
    it draws, which made every gap look twice as big, so `BrandSwitch` with `bleed` also takes its
    layout height down to the drawn 13.2pt
  - No dividers between the rows: with one above and below each, every setting sat in its own
    bordered band. Open at Login is last, so the footer of the sidebar is still the last thing in it
- **Sidebar switches**: `BrandSwitch` is the one definition, used by Scan drives, Check for updates
  and Open at Login, in the sidebar and in the panel footer. `bleed` (default on) is what pulls the
  drawn edge onto the margin; the footer's Open at Login turns it off because Settings, About and
  Quit sit beside it. The side bearing is measured once there: the macOS 27 switch claims 54pt in
  layout and `scaleEffect(0.55)` paints 29.7 of them, so the drawn edge is pulled back onto the
  margin with negative trailing padding rather than a frame, which would clip the hit area. The
  update buttons are plain text rather than stock `Button`s, because the forced accent would make a
  stock button's label red
- **LaunchAtLoginToggle**: brand book §7.2 pattern with hover opacity, defined in
  LaunchAtLoginToggle.swift. It registers in the binding's setter, not an `onChange`, and re-reads
  `SMAppService.mainApp.status` when the view appears and when the app becomes active: the sidebar
  copy lives as long as the settings window, and System Settings can change the login item
  meanwhile. An `onChange` would answer that re-read by calling register() again. The view seeds
  from a cache (`LoginItem.cached`), because `@State`'s initial value is evaluated every time the
  struct is built, on every re-render of a parent, and a ServiceManagement call there was made over
  and over for a value SwiftUI throws away
  Two layouts: `.spread` in the sidebar puts the label left and the switch on the right edge like
  every other row there, `.together` in the panel footer keeps them side by side on the left beside
  Settings, About and Quit. The switch carries no fixed frame and no cursor modifier: on macOS 27 it
  claims 54x24pt in layout and `scaleEffect` shrinks only the drawing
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
- **Cryptex symlinks**: AppDiscovery uses string-based `contentsOfDirectory(atPath:)` + `resolvingSymlinksInPath()` (§22)
- **SPM note**: Asset catalogs don't compile in SPM, so there is no asset catalog in this repo. The
  red accent comes from the UserDefaults override, and menu bar icons are rendered from SVG data

## Conventions

- `defaultIsolation(MainActor.self)` makes @MainActor the default; only `nonisolated` is worth
  writing. `AppDiscovery`, `VolumeScanSettings` and `DiscoveredApp` are `nonisolated` because the
  picker scans in a detached task, and `MenuBarPanel.stopMonitoring()` is, because `deinit` is
- English only in filenames, comments, UI strings, and file content
- Commit messages in English
- No new libraries/patterns without checking existing codebase first
- Icon path data derives from Lucide (ISC): keep the attribution header in LucideIcons.swift and
  the Third-party section in README.md
