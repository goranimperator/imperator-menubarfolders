import SwiftUI

struct FolderPopoverView: View {
    let folder: MenuBarFolder
    /// What a page holds here, which is the folder's setting unless the display
    /// is too short for it. Read instead of `folder.itemsPerPage`, so the pages
    /// the view draws always match the height the panel was given.
    let itemsPerPage: Int
    let gridHeight: CGFloat
    let onOpenApp: (AppEntry) -> Void
    let onOpenSettings: () -> Void
    let onShowAbout: () -> Void
    let onQuit: () -> Void

    @State private var swipe = PageSwipeAccumulator()
    @State private var pager = PanelPager()

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: folder.columnsPerRow)
    }

    private static let widthPerColumn: CGFloat = 80
    private static let cellHeight: CGFloat = 68
    /// The gap in the settings grid too.
    private static let gridSpacing = GridMetrics.spacing
    /// Brandbook 4.1: the grid's band is 16pt at the sides and 12pt above and below. Both
    /// sides together.
    private static let gridPaddingH: CGFloat = 32
    private static let gridPaddingV: CGFloat = 24
    static let headerHeight: CGFloat = 40
    // The login toggle's row, held to 16pt (brandbook 7.2), plus the footer's 12pt
    // above and below (9.2).
    static let footerHeight: CGFloat = 40
    /// No cap. A page holds exactly `itemsPerPage` slots and nothing scrolls inside
    /// it, so capping the height would hide rows with no way to reach them.
    /// `MenuBarManager` fits the page to the room under the menu bar instead.
    // The empty state draws an icon and two lines of text where the grid would be.
    // Returning 0 for it would size the popover to header + footer alone and clip it.
    // Brandbook 7.11's empty state measures 130pt (NSHostingView's fitting size);
    // the 3pt over it is the margin the old constant kept over its measured 123.
    private static let emptyStateHeight: CGFloat = 133
    /// The dots under the grid, with the padding above and below them.
    private static let pageIndicatorPadding: CGFloat = 9
    private static let pageIndicatorHeight = PageDots.size + pageIndicatorPadding * 2

    /// Sized from one page, not from the whole folder: a folder of forty apps
    /// opens the same height as a folder of nine and swipes sideways for the
    /// rest. A folder with fewer apps than a page holds is still only as tall as
    /// it needs, so the setting never pads an almost empty folder.
    static func calculateGridHeight(appCount: Int, columns: Int, itemsPerPage: Int) -> CGFloat {
        guard appCount > 0 else { return emptyStateHeight }
        let onOnePage = min(appCount, itemsPerPage)
        let rows = rowCount(items: onOnePage, columns: columns)
        var height = CGFloat(rows) * cellHeight + CGFloat(rows - 1) * gridSpacing + gridPaddingV
        if pageCount(appCount: appCount, itemsPerPage: itemsPerPage) > 1 {
            height += pageIndicatorHeight
        }
        return height
    }

    // The footer does not fit in whatever width the grid asks for: the login
    // toggle, Settings, About and Quit need more than a two-column grid (188pt)
    // or a three-column one (268pt) provides. It was floored at 300 and "Open at
    // Login" still came out as "Open a...", so the floor is the brandbook's own
    // 340, which is what every other Imperator menu bar panel is wide.
    private static let footerMinWidth: CGFloat = 340

    static func calculateWidth(columns: Int) -> CGFloat {
        max(CGFloat(columns) * widthPerColumn + gridPaddingH, footerMinWidth)
    }

    /// How many apps a page can hold in `availableHeight`, so a tall page shape
    /// on a short display is reduced rather than letting the panel grow past
    /// what the screen shows and crop its own header and footer.
    static func slotsThatFit(availableHeight: CGFloat, columns: Int) -> Int {
        // One row at least: a panel with no room for even that is a display problem, not a
        // reason to draw an empty page.
        let rows = max(1, Int((availableHeight - gridPaddingV + gridSpacing) / (cellHeight + gridSpacing)))
        return rows * columns
    }

    /// What is left for the grid once the header, the footer and the two
    /// dividers have taken theirs.
    static func availableGridHeight(totalAvailable: CGFloat) -> CGFloat {
        totalAvailable - headerHeight - footerHeight - 2
    }

    /// How many of the `wanted` apps a page holds in a panel that has `room` points of height.
    ///
    /// Worked out a second time when the folder needs more than one page: the dots under the grid
    /// take a row of their own, and without it the panel came out up to 25pt too tall.
    static func itemsPerPage(_ wanted: Int, appCount: Int, columns: Int, room: CGFloat) -> Int {
        let grid = availableGridHeight(totalAvailable: room)
        let page = max(1, min(wanted, slotsThatFit(availableHeight: grid, columns: columns)))
        guard pageCount(appCount: appCount, itemsPerPage: page) > 1 else { return page }
        return max(1, min(wanted, slotsThatFit(availableHeight: grid - pageIndicatorHeight, columns: columns)))
    }

    static func calculateTotalHeight(appCount: Int, columns: Int, itemsPerPage: Int) -> CGFloat {
        let grid = calculateGridHeight(appCount: appCount, columns: columns, itemsPerPage: itemsPerPage)
        return headerHeight + 1 + grid + 1 + footerHeight
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                // The folder's own menu bar glyph at 16pt, left of the name, the way
                // imperator-widget-clock and the other popover apps draw their header.
                // Template rendering lets it take the popover's foreground colour instead
                // of the hardcoded white the preview renderer bakes in.
                if let img = folderStatusIcon(folder, size: 16) {
                    Image(nsImage: img)
                        .renderingMode(.template)
                        .foregroundStyle(.primary)
                        .accessibilityHidden(true)   // the name beside it says it
                }
                Text(folder.name)
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider()

            if folder.apps.isEmpty {
                // Brandbook 7.11: a 36pt symbol, the message in .subheadline and the
                // hint in .caption, both .secondary (never .tertiary at that size).
                VStack(spacing: 8) {
                    Image(systemName: "app.dashed")
                        .font(.system(size: 36))
                        .foregroundStyle(.tertiary)
                    Text("No apps yet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Open Settings to add apps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                pagedGrid
                    .frame(height: gridHeight)
            }

            Divider()

            HStack(spacing: 12) {
                LaunchAtLoginToggle()

                Spacer()

                Button(action: onOpenSettings) {
                    HStack(spacing: 4) {
                        Image(systemName: "gear")
                        Text("Settings")
                    }
                    .font(.caption)
                }
                .buttonStyle(PressedButtonStyle())

                // Brand book §10.1: About sits next to Quit in the footer. It closes this
                // panel first, so the About window does not open behind it.
                Button(action: onShowAbout) {
                    Text("About")
                        .font(.caption)
                }
                .buttonStyle(PressedButtonStyle())
                .help("About \(AppIdentity.name)")

                Button(action: onQuit) {
                    Text("Quit")
                        .font(.caption)
                }
                .buttonStyle(PressedButtonStyle())
            }
            // Brandbook 9.2: the footer band is 16pt at the sides and 12pt above and below.
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .frame(width: FolderPopoverView.calculateWidth(columns: folder.columnsPerRow))
        // Brandbook 6.1: the tint over the panel's material, the same one every
        // other Imperator menu bar panel paints. MenuBarPanel lays down the
        // system's `.popover` material and rounds itself at 16.75pt, continuous,
        // so nothing here clips or fills a second time.
        .background(AppColors.popoverBackground)
        // A trackpad or wheel scroll anywhere on the panel turns the page, through the
        // same local monitor the settings window uses: the panel opens with the app
        // active (brandbook 6.1), so the monitor sees its scrolls.
        .background(
            ScrollWheelOverlay { event in
                var accumulator = swipe
                let step = accumulator.direction(for: event)
                swipe = accumulator
                let target = pager.currentPage + step
                guard step != 0, (0..<totalPages).contains(target) else { return }
                pager.turn(to: target)
            }
        )
    }

    private var totalPages: Int {
        pageCount(appCount: folder.apps.count, itemsPerPage: itemsPerPage)
    }

    private func apps(onPage page: Int) -> [AppEntry] {
        let start = page * itemsPerPage
        guard start < folder.apps.count else { return [] }
        let end = min(start + itemsPerPage, folder.apps.count)
        return Array(folder.apps[start..<end])
    }

    /// Every page laid out side by side and slid into view, so a page change is
    /// one offset rather than a swap.
    ///
    /// No ScrollView inside a page. A page is exactly `itemsPerPage` slots and
    /// the panel is sized to hold them, so there is nothing to scroll to, and a
    /// scroll view here would swallow the vertical half of every gesture.
    @ViewBuilder
    private var pagedGrid: some View {
        let width = Self.calculateWidth(columns: folder.columnsPerRow)
        let pages = totalPages
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                // Behind the pages, so a drag that starts on the gaps between
                // icons swipes too. It is the only other place the swipe lives:
                // a second gesture on an ancestor of the cells ran on the same
                // press as the cell's own and raced it for `isSwiping`, and
                // whichever ended first decided, so a swipe begun on an icon
                // could still launch that app.
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .named(PanelPager.space))
                            .onChanged { pager.dragChanged($0.translation.width, totalPages: pages) }
                            .onEnded { pager.dragEnded($0, width: width, totalPages: pages) }
                    )

                // Top aligned, and each page stretched to the full height. A
                // page is only as tall as its own icons, so a last page holding
                // one app was centred in a panel sized for a full one and the
                // icon floated in the middle. The slots start at the top left
                // on every page.
                PageStrip(pager: pager, width: width) {
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(0..<pages, id: \.self) { page in
                            LazyVGrid(columns: columns, spacing: Self.gridSpacing) {
                                ForEach(apps(onPage: page)) { app in
                                    PanelAppCell(app: app, name: app.displayName,
                                                 pager: pager, width: width, totalPages: pages,
                                                 onOpen: onOpenApp)
                                }
                            }
                            .padding(.horizontal, Self.gridPaddingH / 2)
                            .padding(.vertical, Self.gridPaddingV / 2)
                            .frame(width: width)
                            .frame(maxHeight: .infinity, alignment: .topLeading)
                        }
                    }
                }
            }
            .frame(width: width)
            .frame(maxHeight: .infinity, alignment: .topLeading)
            // Swipes are measured here, in a space that stands still. In a cell's own, which the
            // swipe moves, each reading came back less what the swipe had moved already: a drag
            // from an icon shook and followed at half speed.
            .coordinateSpace(.named(PanelPager.space))
            .clipped()

            if pages > 1 {
                PageDots(count: pages, current: pager.currentPage) { pager.turn(to: $0) }
                    .padding(.vertical, Self.pageIndicatorPadding)
            }
        }
    }
}

/// A panel's paging, kept out of the views that only draw. A swipe moves the page
/// strip, the one view that reads `dragOffset`, and a hover redraws only its own
/// cell, so neither rebuilds every icon on every page. Measured on 2026-12-20: a
/// pointer passing back and forth over three icons four times drew 198 cells
/// when the hover and the offset lived on the panel.
@Observable
final class PanelPager {
    var currentPage = 0
    var dragOffset: CGFloat = 0
    /// Set once a press has travelled far enough to be a swipe rather than a
    /// click, so releasing it turns the page instead of launching an app.
    @ObservationIgnored var isSwiping = false

    /// How far a press travels before it stops being a click.
    static let swipeSlop: CGFloat = 6
    /// The name of the coordinate space swipes are measured in.
    nonisolated static let space = "panel"
    static let pageTurn = Animation.interactiveSpring(response: 0.35, dampingFraction: 0.86)

    /// Click and drag sideways, the way the pages move under a finger on a phone.
    /// Past the slop a press is a swipe, and the strip follows it.
    func dragChanged(_ translation: CGFloat, totalPages: Int) {
        if !isSwiping && abs(translation) > Self.swipeSlop {
            isSwiping = true
        }
        guard isSwiping else { return }
        dragOffset = PageSwipe.follow(translation, page: currentPage, pageCount: totalPages)
    }

    /// Ends a swipe and turns the page if it went far or fast enough. Returns false
    /// when the press was no swipe, so a cell can treat it as a click.
    @discardableResult
    func dragEnded(_ value: DragGesture.Value, width: CGFloat, totalPages: Int) -> Bool {
        guard isSwiping else { return false }
        isSwiping = false
        let page = PageSwipe.target(from: currentPage, pageCount: totalPages, release: value, width: width)
        withAnimation(Self.pageTurn) {
            currentPage = page
            dragOffset = 0
        }
        return true
    }

    func turn(to page: Int) {
        withAnimation(Self.pageTurn) { currentPage = page }
    }
}

/// Every page side by side, slid sideways to the current one.
private struct PageStrip<Content: View>: View {
    let pager: PanelPager
    let width: CGFloat
    let content: Content

    init(pager: PanelPager, width: CGFloat, @ViewBuilder content: () -> Content) {
        self.pager = pager
        self.width = width
        self.content = content()
    }

    var body: some View {
        content
            // .leading, not the default .center: this stack is every page
            // side by side, so centring it in one page's width parks the
            // panel half a page off and the offset then slides from the
            // wrong place.
            .frame(width: width, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .topLeading)
            .offset(x: -CGFloat(pager.currentPage) * width + pager.dragOffset)
    }
}

/// One app in the panel. Its hover is its own state, so the pointer entering or
/// leaving it redraws this cell alone.
///
/// Not a `Button`: a button fires on mouse-up wherever the pointer has
/// been, so a swipe that started on an icon launched that app when it was
/// released. The press decides for itself which it was.
private struct PanelAppCell: View {
    let app: AppEntry
    /// Passed apart from `app`, because `AppEntry`'s `==` compares the bundle id
    /// alone: SwiftUI would take a renamed app for the same cell.
    let name: String
    let pager: PanelPager
    let width: CGFloat
    let totalPages: Int
    let onOpen: (AppEntry) -> Void

    @State private var isHovered = false

    var body: some View {
        VStack(spacing: 2) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 40, height: 40)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                .scaleEffect(isHovered ? 1.06 : 1.0)
            Text(name)
                .font(.system(size: 10))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.primary.opacity(isHovered ? 1.0 : 0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        // The one hover the book keeps here: the app icons of a grid (brandbook 7.16).
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .onHover { isHovered = $0 }
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named(PanelPager.space))
                .onChanged { pager.dragChanged($0.translation.width, totalPages: totalPages) }
                .onEnded { value in
                    if pager.dragEnded(value, width: width, totalPages: totalPages) { return }
                    // Only a press that stayed put launches. A bare gesture has
                    // none of a Button's "release inside me" rule, so pressing
                    // an icon and dragging away in any direction used to launch
                    // it on release wherever the pointer had got to.
                    let moved = hypot(value.translation.width, value.translation.height)
                    if moved <= PanelPager.swipeSlop { onOpen(app) }
                }
        )
        // The gesture replaced the button, so the traits and the action it used
        // to carry are declared here instead.
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(name)
        .accessibilityAction { onOpen(app) }
    }
}
