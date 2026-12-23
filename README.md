<p align="center">
  <img src="Resources/AppIcon.png" width="128" height="128" alt="Imperator MenuBarFolders app icon">
</p>

<h1 align="center">Imperator MenuBarFolders</h1>

<p align="center">
  Group your apps into folders that live in the macOS menu bar. Each folder is its
  own menu bar icon; click it and a panel drops down with the apps inside.
</p>

<p align="center">
  <img src="Resources/Screenshots/panel.png" width="340" alt="A folder's panel open from the menu bar, showing a page of app icons">
</p>

<p align="center">
  <img src="Resources/Screenshots/settings.png" width="640" alt="The settings window with the folder list on the left and the app grid on the right">
</p>

## Requirements

Requires macOS 27.3 or later, on Apple silicon. Built and tested on macOS 27.3.

Install at your own risk. The app is not notarized and carries no Apple Developer signature, so
macOS cannot vouch for it. It is provided as is, with no warranty, under the
[MIT license](LICENSE).

## Install

Download the latest zip from
[Releases](https://github.com/goranimperator/imperator-menubarfolders/releases), unzip, and move
`Imperator MenuBarFolders.app` to `/Applications`.

The app is signed with a self-signed certificate and is not notarized, so Gatekeeper blocks the
first launch. Clear the quarantine flag:

```bash
xattr -dr com.apple.quarantine "/Applications/Imperator MenuBarFolders.app"
```

Or open the app once and choose **Done**. Then open **System Settings > Privacy & Security**, scroll
down and choose **Open Anyway**. Right-clicking the app and choosing **Open** no longer gets past
Gatekeeper.

There is no Dock icon. The app lives in the menu bar. On first launch it has no folders yet, so the
settings window opens on its own. Opening the app again, from Finder or Spotlight, shows that window
whenever you need it.

## Permissions

| Permission | What for |
|------------|----------|
| Network | One request a day: the update check, a `GET` to `api.github.com/repos/goranimperator/imperator-menubarfolders/releases/latest`. The app sends its name and version, as the User-Agent GitHub requires. macOS adds your preferred languages, and GitHub sees your IP address, as with any web request. No telemetry, no analytics, nothing about your folders or apps. Turn it off with **Check for updates** in the sidebar. |
| Notifications | One notification per new version, to say an update is out. Asked for only when there is an update to report, never at first launch. Deny it and the row in the sidebar still shows. |

The app requests no Accessibility, Input Monitoring, or Automation grants, and declares no
`NSUsage` keys. It reads `/Applications`, `/System/Applications`, `~/Applications` and
`/Applications/Xcode.app/Contents/Applications` to list what is installed, reads mounted external
drives when **Scan drives for apps** is on, and launches apps through `NSWorkspace`. **Choose
Apps…** in the app picker opens the standard `NSOpenPanel`, so an app anywhere else on disk is
reached by the file dialog rather than by a wider scan. The app is signed with the hardened runtime,
so other programs cannot load their code into it.

The one system integration is **Open at Login**, the toggle in the panel footer and in the
settings window sidebar. It calls `SMAppService.mainApp.register()`, which adds the app to Login
Items in System Settings. Turning the toggle off unregisters it.

## Use

Each folder you create becomes its own icon in the menu bar. Click an icon and a panel drops down
with that folder's apps; click an app to launch it. Clicking the same icon again closes the panel,
as does Escape, a click in another app, or switching to another app. The panel footer holds the
**Open at Login** toggle on the left, and **Settings**, **About** and **Quit** on the right.

An app that has been moved since you added it opens from where it is now. If it is gone, or on a
drive that is not connected, the app says so.

The settings window is where folders are built:

| Control | What it does |
|---------|--------------|
| Add Folder | Create a folder |
| Folder icon | Open the icon picker: 138 SF Symbols, searchable, or paste your own SVG |
| Double-click the folder name | Rename the folder; the name is also the menu bar icon's tooltip. Return or a click elsewhere saves, Escape keeps the old name |
| Icon | Size of the folder's menu bar icon: any size from 12 to 22 pt, 18 by default |
| Per row | 2 to 6 apps per row in the panel |
| Per page | How many apps one page holds before the grid pages sideways. The menu has the sizes that fill whole rows, and a new Per row takes the nearest of them |
| Arrange | Wiggle the icons so they can be moved and removed; holding an app does the same |
| Add Apps | Pick from everything installed; apps marked **Menu bar app** declare `LSUIElement` |
| Choose Apps… | Pick apps anywhere on disk, for anything the scan does not reach |
| Scan drives for apps | Look for apps on mounted external drives, with one switch per drive under it |
| Check for updates | Ask GitHub once a day for a newer release; **Check Now** asks straight away |
| Double-click an app, or right-click it and choose **Rename** | Give it a custom label. Return or a click elsewhere saves, Escape keeps the old label |
| Eye | Hide a folder from the menu bar, or bring it back |
| Right-click a folder | Hide it or bring it back, rename it or delete it |
| Drag | Reorder folders in the sidebar, or, while arranging, apps in the grid: the row or icon lifts and the rest slide out of its way. The menu bar icons follow the sidebar order |

The panel sizes itself from one page rather than from the whole folder, so a folder of forty apps
opens the same height as a folder of nine and pages sideways for the rest. A folder with fewer apps
than a page holds is only as tall as it needs. If the page shape asks for more height than the
display has below the menu bar, the panel holds fewer apps per page and makes more pages, rather
than growing past the screen and cutting off its own footer.

The sidebar ends in a **Settings** section that folds open and shut: Scan drives for apps, Open
at Login and Check for updates. It starts shut every time and opens without animation. While an
update is waiting it shows a white dot beside its name, so shut does not hide it.

**Scan drives for apps** is in the Settings section of the sidebar and is on by default. The four
standard app directories are walked in full; a mounted external drive is walked three levels deep,
which reaches an app on the disk itself, in a folder on it, and one below that. The cap is there
because a drive is a whole filesystem, and a Time Machine store is skipped outright. Each mounted
drive gets its own switch under the master one. The choice belongs to the drive itself, so it is
kept when the drive is unplugged or renamed, and two drives with the same name each have their own.
Anything deeper than the cap, on a network share, or on a drive you switched off is reached with
**Choose Apps…** in the app picker.

**Check for updates** is in the same Settings section and is on by default. Once a day
the app asks GitHub for the latest published release and compares its tag with its own version,
numerically per component, so 1.0.10 counts as newer than 1.0.9. A newer one shows in the Settings
section, with a **Download** button, and as one notification per version; **Download** and the
notification both open the release page, and nothing else. **Check Now** runs the check even with
the switch off, because it is an explicit request. Only a successful check counts toward the day, so
a failure is retried within the hour, and a failed re-check does not take away an update the app has
already found. A restart does not either: the update stays in the Settings section until you have
installed it. Switching the check off stops the daily check and clears the update. Switching it on
again checks at once.

Updating is still by hand. The app is not notarized, so a downloaded update meets Gatekeeper exactly
like the first install: choose **Done**, then clear the quarantine flag again.

```bash
xattr -dr com.apple.quarantine "/Applications/Imperator MenuBarFolders.app"
```

Type that rather than pasting it from a chat window: a pasted line can come out with curly quotes
or a non-breaking space, and `xattr` then answers "No such file".

A hidden folder keeps its apps and its row in the settings window; it just owns no menu bar icon.
The eye at the right of the row toggles it.

Deleting the last folder reopens the settings window, and so does hiding the last visible one or
starting the app with every folder hidden: no menu bar icons are left then, and with no Dock icon
there would be no way back in.

Folders are stored as one JSON file:

```
~/Library/Application Support/MenuBarFolders/folders.json
```

If part of that file cannot be read, the app loads the folders that did read, tells you at launch,
and keeps the original untouched as `folders.unreadable-<time>.json` next to it before anything
is saved. One damaged folder costs that folder, not all of them. A file written by a newer version
of the app is copied aside once as `folders.newer-<time>.json`, so going back and forth between
versions cannot lose what the older one does not know about. The five newest copies of each kind are
kept.

If a change cannot be saved, a line at the top of the sidebar says so until a save works again.

## Build from source

```bash
make install
```

Builds release, bundles, codesigns, installs to `/Applications`, and launches. Other targets:

```bash
make run
```

```bash
make clean
```

```bash
make test
```

The tests are in `Tests/`. They use files and settings of their own and never your folders, your
settings or the network.

The build passes `-platform_version macos 27.3 <installed SDK>` to the linker. AppKit decides which
generation of a control to draw from the `sdk` field in the binary's `LC_BUILD_VERSION`, and SwiftPM
stamps that field from `platforms:` rather than from the SDK it compiled against, so without the flag
the app would report `sdk 27.3` whatever SDK built it. The flag sets the two independently:
`minos 27.3`, `sdk` whatever is installed.

The minimum macOS is written in three places: `platforms:` in `Package.swift`,
`LSMinimumSystemVersion` in `Info.plist` and `MIN_MACOS` in the `Makefile`. The build stops if they
disagree. After linking it checks that the binary is arm64 only, with `minos 27.3`.

Signing uses the self-signed `Imperator Dev` identity by default. It has to be a stable identity
rather than ad-hoc: the login item registration is keyed to the bundle's designated requirement, and
ad-hoc signing mints a new hash on every build, so each update would look like a different app and
drop the registration. Override it if you do not care:

```bash
make build CODESIGN_IDENTITY=-
```

## Release

Build a zip without touching git or the remote:

```bash
make dist VERSION=x.y.z
```

Cut a full release, which bumps `Info.plist`, commits, tags `vx.y.z`, pushes, and publishes a GitHub
release with the zip attached:

```bash
make release VERSION=x.y.z
```

Requires the [GitHub CLI](https://cli.github.com) (`brew install gh`, then `gh auth login`). Write
the release notes in `release-notes.md` and commit them first: the release publishes that file as
its notes. It stops on a dirty working tree, an untracked file in `Sources` or `Resources`, a branch
other than `main`, a version that is not newer than the newest tag, or a tag that already exists.
Tags are `v` plus a plain `x.y.z` or `x.y.z.w` version (`v1.0.0`); the release title carries the app
name. `CFBundleVersion` is set from `git rev-list --count HEAD`, plus one for the release commit, and
is never edited by hand. The `release` target is in `imperator.mk`, the part every Imperator app
shares.

## Layout

| Path | Role |
|------|------|
| `Sources/MenuBarFolders/main.swift` | Entry point, `.accessory` activation policy, forced dark mode |
| `Sources/MenuBarFolders/AppDelegate.swift` | Lifecycle, settings window, app menu with Cmd+Q |
| `Sources/MenuBarFolders/AppColors.swift` | Brand colour |
| `Sources/MenuBarFolders/AppIdentity.swift` | The app's name and its GitHub repo, read by the files it shares with Imperator DockFolders |
| `Sources/MenuBarFolders/Models/AppEntry.swift` | One app in a folder, `Codable`: path, bundle id, custom label, and its icon, cached and loaded off the main thread at launch |
| `Sources/MenuBarFolders/Models/MenuBarFolder.swift` | One folder, `Codable`: name, icon or pasted SVG, apps, page shape, menu bar icon size, whether it is hidden, and the limits its decoder clamps to |
| `Sources/MenuBarFolders/Services/FolderStore.swift` | `@Observable` store, JSON persistence |
| `Sources/MenuBarFolders/Services/FolderFile.swift` | Reads folders.json one folder at a time and keeps a copy of anything unreadable |
| `Sources/MenuBarFolders/Services/MenuBarManager.swift` | One `NSStatusItem` per folder, panel lifecycle |
| `Sources/MenuBarFolders/Services/MenuBarPanel.swift` | The menu bar panel itself: corner, material, dismissal |
| `Sources/MenuBarFolders/Services/AppScan.swift` | Finds the app bundles in the app directories and on external drives |
| `Sources/MenuBarFolders/Services/AppDiscovery.swift` | The app picker's list: name, icon, bundle id and `LSUIElement` of what the scan found |
| `Sources/MenuBarFolders/Services/VolumeScanSettings.swift` | The external drives, and which of them to scan |
| `Sources/MenuBarFolders/Services/Array+Merging.swift` | Adds the apps chosen in the file dialog to the picker's list, each app once |
| `Sources/MenuBarFolders/Services/AppLocation.swift` | Where an app in a folder is now, when it has been moved since |
| `Sources/MenuBarFolders/Services/AppPresence.swift` | Which apps of the folder on screen are missing from disk, checked in the background |
| `Sources/MenuBarFolders/Services/GridPaging.swift` | The rules for pages, with no views in it: when a swipe or the wheel turns one, the sizes on offer, and where each slot sits |
| `Sources/MenuBarFolders/Services/UpdateChecker.swift` | The daily release check and the one notification per version |
| `Sources/MenuBarFolders/Services/LaunchAtLogin.swift` | Open at Login: one shared value, read from macOS |
| `Sources/MenuBarFolders/URL+FileSystemPath.swift` | `URL.fileSystemPath`: a path as the old `path` property gave it, decoded and with no trailing slash |
| `Sources/MenuBarFolders/Views/ClickAwayEndsEditing.swift` | A click outside a name field ends the edit, so the click saves it |
| `Sources/MenuBarFolders/Services/FolderIcons.swift` | The 138 SF Symbols in the picker's order, the symbol each earlier icon name became, and pasted SVGs, cached as `NSImage` |
| `Sources/MenuBarFolders/Views/AboutPanel.swift` | Brand book §10 About panel, `NSPanel` 300x260pt |
| `Sources/MenuBarFolders/Views/AppGridCarousel.swift` | The paged app grid: arranging, swiping, remove badges, renaming, and the monitor behind the hold and the right-click menu |
| `Sources/MenuBarFolders/Views/AppPickerView.swift` | Add Apps: the searchable list of installed apps, scanned in the background, and **Choose Apps…** for apps anywhere on disk |
| `Sources/MenuBarFolders/Views/AppCountText.swift` | "1 app", "2 apps" |
| `Sources/MenuBarFolders/Views/BrandSwitch.swift` | The sidebar switch: stock, brand tint, drawn edge on the margin |
| `Sources/MenuBarFolders/Views/ContentView.swift` | The settings window: the sidebar beside the detail pane, and the new folder sheet |
| `Sources/MenuBarFolders/Views/DragGrip.swift` | The two-column dot grip on reorderable rows |
| `Sources/MenuBarFolders/Views/DropLanding.swift` | Glides a dropped app or folder row into its place, by giving the drag image the place's frame through SwiftUI's private drop view |
| `Sources/MenuBarFolders/Views/ExternalDrivesView.swift` | The drive scan switches, in the Settings section |
| `Sources/MenuBarFolders/Views/FolderDetailView.swift` | The detail pane: the folder's header with Arrange and Add Apps, the Icon, Per row and Per page bar, and the app grid |
| `Sources/MenuBarFolders/Views/FolderListView.swift` | The sidebar's folder rows: grip, glyph, name, eye and trash, the name field, the right-click menu, and their drag to reorder |
| `Sources/MenuBarFolders/Views/FolderPopoverView.swift` | The menu bar panel's content: header, paged app grid, page dots and footer, with the paging kept apart so a hover or a swipe redraws little |
| `Sources/MenuBarFolders/Views/GridPreview.swift` | The page shape drawn small, at the end of the bar over the grid |
| `Sources/MenuBarFolders/Views/IconPickerView.swift` | The icon picker: the SF Symbols, searchable by name or by an earlier icon's name, and Paste SVG |
| `Sources/MenuBarFolders/Views/LabelledPicker.swift` | The Icon, Per row and Per page menus |
| `Sources/MenuBarFolders/Views/LaunchAtLoginToggle.swift` | The Open at Login switch in the panel footer and in the sidebar |
| `Sources/MenuBarFolders/Views/PageDots.swift` | The dots under a paged grid; VoiceOver gets them as one stepper |
| `Sources/MenuBarFolders/Views/PressedButtonStyle.swift` | The plain button: no hover state, 0.7 opacity only while pressed |
| `Sources/MenuBarFolders/Views/ReorderDifference+Apply.swift` | Applies the move of a drag to reorder to a list, Apple's example |
| `Sources/MenuBarFolders/Views/ResetIcon.swift` | Imperator EQ's reset icon, drawn in code, on the button that gives an app back its own name |
| `Sources/MenuBarFolders/Views/SearchField.swift` | The search field at the top of a picker |
| `Sources/MenuBarFolders/Views/SidebarActionLabel.swift` | The icon and title of the sidebar's action rows, one width and one gap for all |
| `Sources/MenuBarFolders/Views/SidebarSettingsView.swift` | The Settings section: one folding header over the drive scan, Open at Login and the update check |
| `Sources/MenuBarFolders/Views/UpdateCheckerView.swift` | The update switch, status and Check Now |
| `Tests/MenuBarFoldersTests/` | The tests, in Swift Testing |
| `Resources/` | `Info.plist`, app icon and the README screenshots |
| `imperator.mk` | `make release`, the part every Imperator app shares |
| `release-notes.md` | The notes for the next GitHub release |
| `GATES.md` | The gate ledger of the 2026-12-20 brand book pass and the performance round after it |

The menu bar panel is drawn by `MenuBarPanel`, an `NSPanel`, rather than by `NSPopover`. macOS 27
draws its own menu bar panels as plain rounded rectangles with no arrow and no open or close
animation, and `NSPopover` draws neither that shape nor that corner and exposes no radius to set.
`MenuBarPanel` is the class in section 6.1 of the Imperator brand book: a 16.75pt corner with a
continuous curve, the corner of macOS 27.3's own menu bar panels, and a top edge that sits on the
menu bar's bottom edge. Like those panels, it opens and closes with no animation.

The sidebar reorders with SwiftUI's own drag to reorder, `.reorderable()` on the rows and
`.reorderContainer(for:)` around them, rather than with `List` and `.onMove`. On macOS a List
reorders through a system drag session: a translucent copy of the row follows the pointer and an
insertion line marks the target, while the rows themselves stay put until the drop. Here the row
lifts and the others slide out of its way. Let go and it glides into its place, and the new order is
written once, on the drop. The
**Move Up** and **Move Down** accessibility actions move a row without a pointer.

The app grid works the same way, arranged as an iPhone home screen is. Holding an app, or pressing
Arrange, starts arranging: the icons wiggle and remove badges appear. A held app can be dragged on
at once, without letting go. Drag an icon and it lifts, the others slide out of its way, and
holding it at a side edge turns the page. Let go and it glides into its slot. Every page sits side
by side in one layout, so a move to another page is an ordinary move. **Done**, Escape or a click
anywhere but on an icon or its name stops arranging, and the **Move Left** and **Move Right** accessibility actions
move an app without a pointer.
The grid and the menu bar panel page sideways three ways: a two-finger swipe on a trackpad, a
mouse wheel, or clicking and dragging the grid to the side. The sidebar does not page; it scrolls.
A trackpad reports a whole gesture, so a page turn is a horizontal swipe and vertical scrolling is
left alone; a plain wheel reports none of that and gets its own rule: one notch, on whichever axis it
has, turns a page. The settings window and the menu bar panel read those scrolls through the same local
monitor: the app is made active when the panel opens, so the monitor sees the panel's scrolls too.

Swift 6 language mode with what Xcode 27 gives a new app: `defaultIsolation(MainActor.self)`,
`NonisolatedNonsendingByDefault`, `InferIsolatedConformances` and `MemberImportVisibility`.
Everything is on the main actor unless it is marked `nonisolated`, and the compiler rejects data
races instead of warning. What waits on the disk or on a system service runs off the main actor, in
`@concurrent` functions: the app scan, which closing the picker cancels, the list of drives, the
check for missing apps, the icons loaded at launch and the Open at Login status. Every image drawn
in code is made in a `nonisolated` function, because AppKit calls its drawing handler on whatever
thread draws the image. `FolderStore` is `@Observable`, so a view is redrawn by the properties it
actually read rather than by every change to the store.

A SwiftPM executable with no dependencies. `LSUIElement` is true, so there is no Dock icon; the
status items are the entire interface. `MenuBarManager` keys each status item's click back to its
folder UUID with `objc_setAssociatedObject`, because `NSStatusBarButton` carries no user data of its
own.

The folder icons are Apple's SF Symbols, drawn by the system into template `NSImage`s so macOS
tints them for light and dark menu bars. Each symbol's drawn part is measured and fitted into the
24-unit box the earlier icons sat in, so a symbol fills the menu bar as they did. A folder saved
with one of the earlier icons is read as the symbol that replaced it. A pasted SVG is drawn by the
system too, and by one function everywhere, so the picker's preview is what the menu bar gets.

`AppScan` lists apps with the string-based `contentsOfDirectory(atPath:)` and then resolves
symlinks, because on macOS Sequoia and later some system apps are Cryptex symlinks that the
URL-based API skips. The four standard directories are searched however deep they go, because they
are small and known. A mounted drive is a whole filesystem, so it is searched three levels down, and
an app exactly at the limit is still found. Linked folders are followed. A folder that has been
searched is searched again only when more levels are left than the first time, so a ring of links
ends and a link far down does not hide what lies deeper.

Some files are the same in Imperator DockFolders, and each of them says so on its first line: the
app grid and its paging rules, the scan and the choice of drives, the update check, Open at Login,
the check for missing apps, and the smaller controls of the settings window. A change to one is
copied to the other app unchanged.

## License

[MIT](LICENSE) &copy; Goran Imperator
