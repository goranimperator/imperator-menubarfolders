import Foundation

struct MenuBarFolder: Identifiable, Codable, Hashable {
    /// The limits the store holds a setting to, shared with the decoder so a value read from
    /// disk meets the same ones. A `columnsPerRow` of 0 from a hand-edited file made the grid
    /// maths divide by zero and trap, on every launch that touched the folder.
    static let columnRange = 2...6
    static let itemsPerPageRange = 2...30
    /// The menu bar glyph sizes the Icon dropdown offers, in points: every size from 12 to 22,
    /// largest first (Goran, 2026-12-20). 22 is the height of the status item button, and
    /// 18 is the size every folder had before the choice existed.
    static let iconSizes = Array((12...22).reversed())
    static let defaultIconSize = 18

    static func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    /// A folder name with its surrounding whitespace removed, or nil when nothing is left. One
    /// rule for creating and renaming: a name of spaces made a status item with an invisible
    /// tooltip.
    static func cleanName(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    let id: UUID
    var name: String
    var iconName: String
    var customSVG: String?
    var apps: [AppEntry]
    var order: Int
    var columnsPerRow: Int
    /// How many apps one page of the grid holds. The panel is sized from this
    /// rather than from the app count, so a folder of forty apps opens the same
    /// size as a folder of nine and swipes sideways for the rest.
    var itemsPerPage: Int
    /// Size of this folder's menu bar icon, one of `iconSizes`.
    var menuBarIconSize: Int
    /// Hidden folders keep their apps but get no menu bar icon.
    var isHidden: Bool

    init(name: String, iconName: String = "folder", customSVG: String? = nil, apps: [AppEntry] = [], order: Int = 0, columnsPerRow: Int = 3, itemsPerPage: Int = 9, isHidden: Bool = false) {
        self.id = UUID()
        self.name = name
        self.iconName = iconName
        self.customSVG = customSVG
        self.apps = apps
        self.order = order
        self.columnsPerRow = columnsPerRow
        self.itemsPerPage = itemsPerPage
        self.menuBarIconSize = Self.defaultIconSize
        self.isHidden = isHidden
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        // A folder saved with a Lucide name is given the SF Symbol that replaced it.
        iconName = FolderIcons.symbolName(for: try container.decode(String.self, forKey: .iconName))
        customSVG = try container.decodeIfPresent(String.self, forKey: .customSVG)
        apps = try container.decode([AppEntry].self, forKey: .apps)
        order = try container.decode(Int.self, forKey: .order)
        columnsPerRow = Self.clamp(try container.decodeIfPresent(Int.self, forKey: .columnsPerRow) ?? 3, to: Self.columnRange)
        // Added after 1.1.4. 9 fills a three-column page three rows deep, which is
        // the default column count, so a folder written before this reads as one
        // page of nine rather than changing shape.
        itemsPerPage = Self.clamp(try container.decodeIfPresent(Int.self, forKey: .itemsPerPage) ?? 9, to: Self.itemsPerPageRange)
        // Added after 1.1.5.1. A value outside the offered sizes falls back to the default.
        let size = try container.decodeIfPresent(Int.self, forKey: .menuBarIconSize) ?? Self.defaultIconSize
        menuBarIconSize = Self.iconSizes.contains(size) ? size : Self.defaultIconSize
        // Added after 1.1.1, so folders.json written before it has no key here.
        isHidden = try container.decodeIfPresent(Bool.self, forKey: .isHidden) ?? false
    }

    static func == (lhs: MenuBarFolder, rhs: MenuBarFolder) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
