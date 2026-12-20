# Imperator MenuBarFolders: brandbook pass gates (2026-12-20)

The book's rules up to D-88 and the copyright decision, applied to Imperator MenuBarFolders.
Each runnable gate prints a token on success; the manual ones are Goran's or need a reading.

- [x] G1: the brandbook check fails on nothing; the bundle id (D-23) and the 18pt and 21pt sizes are declared exceptions, both Goran's decisions
  CHECK: python3 ../imperator-apps-brandbook/tools/check.py --path . | tail -1
  EXPECT: result: 0 failing, 2 declared exceptions
  EVIDENCE: automatic-evidence=v1; definition-sha256=7e440964d641190af066848aa6f5fbf86b75cead66e3a7d8aa9f432af3b0abc2; exit=0; EXPECT=matched; output-sha256=7441c8111e59cb75e5a4e8b6225d619a21e72c90074d8599eb9d21310a707aed; output-bytes=50; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G2: the release build has no warnings, requires macOS 27.3 and is stamped with the installed SDK
  CHECK: make build 2>&1 | grep -c "warning:" | grep -qx 0 && otool -l "build/Imperator MenuBarFolders.app/Contents/MacOS/MenuBarFolders" | grep -A4 LC_BUILD_VERSION | tr -s ' ' | grep -q "minos 27.3" && otool -l "build/Imperator MenuBarFolders.app/Contents/MacOS/MenuBarFolders" | grep -A4 LC_BUILD_VERSION | tr -s ' ' | grep -q "sdk 27.3" && echo BUILD_STAMP_OK
  EXPECT: BUILD_STAMP_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=530a6a966d48aad75db23481c8d7d1fb9da001ebf43e4b0e5f1a8136978e8771; exit=0; EXPECT=matched; output-sha256=28d13c06125593ad9598143d558fc87257d4968cd7e5b14288bd9cfcc5116e79; output-bytes=15; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G3: macOS 27.3 is the minimum in Package.swift, Info.plist and the Makefile
  CHECK: grep -q '.macOS("27.3")' Package.swift && /usr/libexec/PlistBuddy -c "Print :LSMinimumSystemVersion" Resources/Info.plist | grep -qx 27.3 && grep -q "27.3" Makefile && echo MIN_273_OK
  EXPECT: MIN_273_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=73c3fc7749f1f94a3f0dfe6d6870510c06f4fcfd09f9ce94bfb630de48ef1916; exit=0; EXPECT=matched; output-sha256=70ceaf343e855e861f5be7e8ee7f599209e4c48c181d56bb7a8642cc772a33c9; output-bytes=11; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G4: the menu bar panel is the book's 6.1 class, word for word as Imperator EQ carries it; the page swipe's scroll comes through the local monitor (Goran: the best and most efficient way)
  CHECK: diff -q Sources/MenuBarFolders/Services/MenuBarPanel.swift ../imperator-eq/Sources/ImperatorEQ/MenuBarPanel.swift >/dev/null && ! grep -rq "PanelScrollRelay\|onScrollWheel" Sources && echo PANEL_IS_BOOK_CLASS
  EXPECT: PANEL_IS_BOOK_CLASS
  EVIDENCE: automatic-evidence=v1; definition-sha256=95fd2c1cd1c59da6fe5ea2d40c78266ae35200f95412e29b33b77aff9d995736; exit=0; EXPECT=matched; output-sha256=6161c94748beb826556f962c67ca627d9cdbf19a974c176db5b4a47254af6b10; output-bytes=20; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G5: nothing in the app has a hover state but the app icons of the panel's grid, the one hover 7.16 keeps (brandbook 7.1, 7.5, 7.16)
  CHECK: ! grep -rln "onHover\|isHovered\|HoverButton\|hoverFill\|hoverDimmed" Sources | grep -v "Views/FolderPopoverView.swift" && ! grep -q "HoverButton" Sources/MenuBarFolders/Views/FolderPopoverView.swift && test "$(grep -c "onHover" Sources/MenuBarFolders/Views/FolderPopoverView.swift)" = 1 && echo NO_HOVER_BUT_GRID_ICONS
  EXPECT: NO_HOVER_BUT_GRID_ICONS
  EVIDENCE: automatic-evidence=v1; definition-sha256=8b18bbeeed2b16826a4c65b2fadec2f293becb0b8f65b06a596a7919f2025d72; exit=0; EXPECT=matched; output-sha256=cdbe942e97205a4fdaa491cbce9590c5868f4fa986ac54e793f3781c98499060; output-bytes=24; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G6: the sidebar folders and the app grid reorder with Apple's own drag to reorder (7.18)
  CHECK: grep -q ".reorderable()" Sources/MenuBarFolders/Views/FolderListView.swift && grep -q "reorderContainer(for:" Sources/MenuBarFolders/Views/FolderListView.swift && grep -q ".reorderable()" Sources/MenuBarFolders/Views/AppGridCarousel.swift && grep -q "reorderContainer(for:" Sources/MenuBarFolders/Views/AppGridCarousel.swift && echo REORDER_NATIVE
  EXPECT: REORDER_NATIVE
  EVIDENCE: automatic-evidence=v1; definition-sha256=80c2ad7c3f1b774037e45bf78724ce3a5cd93bea565ca9308105207290c61baf; exit=0; EXPECT=matched; output-sha256=0245d96efc3eff52039c80a7b53130ed147672c6d164970e2ebb627fc9ed83c4; output-bytes=15; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G7: the revert-name button uses Imperator EQ's reset icon, drawn in code (Goran, 2026-12-20)
  CHECK: grep -rq "startAngle: 180, endAngle: 135, clockwise: false" Sources && ! grep -rq '"arrow.counterclockwise"' Sources && echo RESET_ICON_FROM_EQ
  EXPECT: RESET_ICON_FROM_EQ
  EVIDENCE: automatic-evidence=v1; definition-sha256=37665c2ff27bcaf56e43bf4cff6ad23da96bcf3c1dde8abbca2c3a9f6bad4d90; exit=0; EXPECT=matched; output-sha256=ce3cf31f0efc86a435dcecd5d5b07e39acfbfdff1473697c82120b04352ce797; output-bytes=19; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G8: Open at Login is one shared value, read by every switch that shows it (7.2)
  CHECK: grep -rq "final class LaunchAtLogin" Sources && echo LOGIN_SHARED
  EXPECT: LOGIN_SHARED
  EVIDENCE: automatic-evidence=v1; definition-sha256=c1d53bf8af9d0d682fb36be0400548cf2708fc8f236e62fd343ef6177d930705; exit=0; EXPECT=matched; output-sha256=85b21d9f4e3d3ae723c5a83fa758623089e9ce71bd7090374559187a50c2f793; output-bytes=13; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G9: the release goes through the shared imperator.mk with its notes in release-notes.md
  CHECK: grep -q "^include imperator.mk" Makefile && grep -q "^RELEASE_NOTES_FILE = release-notes.md" Makefile && test -s release-notes.md && make -n release VERSION=9.9.9.9 >/dev/null 2>&1 && echo RELEASE_PART_OK
  EXPECT: RELEASE_PART_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=e6f40b3c55be5028961dd8ed1eaad141db94dd18b6dec5524d8d48773ee96568; exit=0; EXPECT=matched; output-sha256=3f8471cc9414e997f3f745b2c7da7a3fe51a2b4bb61d799997e793108cdba3b9; output-bytes=16; shell=/bin/sh; path=693a388e39bb/33 entries

- [x] G10: Periphery finds no unused code beyond the kept exceptions (manual review of the scan)
  EVIDENCE: 2026-12-20, Periphery 3.8.0 on a release index with Codable, Equatable and previews retained: 4 findings, all removed (NSColor.hexString, UpdateChecker.isScheduled with no probe left to read it, and the unused width parameter of rubberBanded in both grids, which predates the pass); the rescan finds 0.

- [x] G11: every deviation the full brandbook audit found is fixed or listed as a question for Goran (manual)
  EVIDENCE: 2026-12-20. Every row of the full brandbook audit is fixed or decided by Goran. Fixed: the panel class and its scroll route, hover, .caption2, the error colour, the switches and the shared Open at Login, the panel footer and grid band (16/12), the 7.11 empty state, the 13pt row names and the count, the grip, the icon sheet's buttons and shortcuts, the About link and copyright, the settings window's first-open centring, the double-click rename, the progress indicator, Apple's reorder in both lists. Decided by Goran and written into the book: the window keeps its own settings and sidebar measures (6.4), the grey selection (7.5), the 18pt and 21pt sizes (3.2, declared in check.py), the menu Pickers (7.20, measured safe), the standard window buttons (7.1), the grid panel's width (5.1), the user's own header glyph (9.1), the bundle id (D-23), 12 to 22pt icons (8.1), and SF Symbols instead of Lucide (7.21). The book's own conflicts (.tertiary at 10pt, the section 23 checklist) are fixed.

- [x] G12: README and CLAUDE.md describe the app as it now is (manual review)
  EVIDENCE: 2026-12-20: README and CLAUDE.md rewritten against the source (requirements, build, release, panel, reorder, grid, icons, settings, layout table; the Lucide attribution gone), the last stale lines fixed by hand (DRAG-GRIP.md, plus.circle.fill), both README pictures retaken from the installed build, release-notes.md written.

- [x] G13: Goran has looked at the installed app and approved it, the drag by hand included
  EVIDENCE: 2026-12-20. Goran looked at the installed app through the pass and approved it: the settings window, the SF Symbols and their sizes, the grey selection, the picker, and the drags by hand (moves to another page, the hold going straight on into the drag, the glide on the drop). He then asked for the release.

## Performance round (2026-12-20, after v1.1.5.6)

The /code-review performance pass found 14 issues that predate the brandbook pass. Two are in the
book's `MenuBarPanel` class (`hidesOnDeactivate`, `sizingOptions`) and stay for the book, so the
class stays byte for byte EQ's (G4).

- [x] G14: no view asks the disk whether an app exists; the check runs in a `@concurrent` function
  CHECK: ! grep -rn "fileExists" Sources/MenuBarFolders/Views && grep -q "@concurrent" Sources/MenuBarFolders/Services/AppPresence.swift && echo PRESENCE_OK
  EXPECT: PRESENCE_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=c56d5b0b9cc8883167be1b6f20f76ad31b135cefaf6fd07a6c269168873bb8e5; exit=0; EXPECT=matched; output-sha256=b548ffc90469b39c09bd1ccbb8428d02c32136250c787f32e430d8278163f9bf; output-bytes=12; shell=/bin/sh; path=693a388e39bb/33 entries
- [x] G15: the probes of the round are gone from the source
  CHECK: ! grep -rn "TEMPPROBE\|PerfProbe\|claude-501" Sources && echo PROBES_GONE
  EXPECT: PROBES_GONE
  EVIDENCE: automatic-evidence=v1; definition-sha256=05145be53a0c27afe0f740a566c3c4def0f4e8aa5303dbcc2ddb2af844f6ecb0; exit=0; EXPECT=matched; output-sha256=3096dd8e061cb636c11aafea8fa8709c25e7aac4b90f64c3d921028f90b57692; output-bytes=12; shell=/bin/sh; path=693a388e39bb/33 entries
- [x] G16: a hover redraws only the cells it enters and leaves
  EVIDENCE: 2026-12-20, a probe counting cell bodies, the pointer moved with no button down back and forth over the first row of three icons, four passes, in the real panel. Before (hover and offset on the panel): 198 cell bodies, and 22 to open the panel. After (`PanelAppCell` owns its hover, `PageStrip` reads the offset): 18, and 11 to open. A drag swipe from the gap between the first two rows still turned to page 2 (FinderTerminal..CRT, then RetroPong, Docks), and nothing launched.
- [x] G17: every background read runs off the main thread
  EVIDENCE: 2026-12-20, a probe writing `Thread.isMainThread` from each function, one file per function, while the app launched, a panel opened, Settings opened, the sidebar's settings opened and the app picker opened and was cancelled: icons main=false (1), login main=false (3), presence main=false (1), scan main=false (1), volumes main=false (1).
- [x] G18: closing the settings window takes its monitors with it, and nothing else changes
  EVIDENCE: 2026-12-20, through Accessibility. Escape closed an open panel (control, 1 to 0). Settings closed while arranging, then a panel opened: Escape closed it (1 to 0). Settings opened from the second panel showed the Apps folder (App Store, Chess, Calculator) and from the first the Imperator folder (FinderTerminal, AirDrop). The window reopened at its frame, (470, 131, 740, 619).
- [x] G19: the store writes only when something changed, and once per add
  EVIDENCE: 2026-12-20, FolderStore with its own file in the scratchpad (never Goran's): three apps added with one call and a write (ADD apps=3 wrote=true); a rename to the same name left the file's digest unchanged (NOOP_RENAME unchanged=true); a real rename changed it (REAL_RENAME changed=true name=Mine); adding the same apps again added none (READD apps=3).
- [x] G20: Periphery finds nothing and the build has no warnings
  EVIDENCE: 2026-12-20, release index: 0 findings, 0 warnings, after removing two fields it found (`settingsCloseObserver`, which only held the observer, and `PanelAppCell.path`, which nothing read).
- [x] G21: arranging costs less, and the wiggle still looks right
  EVIDENCE: 2026-12-20. CPU of the app over 5 s while arranging the Imperator folder (11 apps, two pages, 60 Hz display): 30.5% before; 30.2% with the wiggle on nearby pages only and its phase worked out once (a two-page folder wiggles every icon either way); 21.7% at 30 frames a second. A sample showed no hot spot in the app's own code. Goran looked at the 30 fps wiggle: it looks good, keep it.
- [x] G22: Goran has tried the performance build: the panel's hover and swipe, the settings window, arranging
  EVIDENCE: 2026-12-20, Goran after trying the installed builds: "allt funkar" (everything works), and the go for release 1.2.0.0.
