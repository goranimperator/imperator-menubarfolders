import SwiftUI

enum AppColors {
    static let brand = Color(red: 0xa0/255.0, green: 0x18/255.0, blue: 0x18/255.0)

    /// Brandbook 6.1: the popover's surface is the system material with this
    /// tint over it, which is what every Imperator menu bar app paints. It was
    /// `NSColor.controlBackgroundColor` here, an opaque system grey that hid
    /// the material and made this popover the odd one out next to the others.
    static let popoverBackground = Color.black.opacity(0.15)

    /// Brandbook 2: an error mark, light enough to read on the dark window where brand
    /// red is not: the SVG that would not parse, an app that is missing.
    static let error = Color(red: 0.9, green: 0.3, blue: 0.3)

    /// Brandbook 7.5: one quiet grey for a tile in the window, the folder icon's tile, the
    /// selected sidebar row and the filled cells of the page-shape preview (Goran,
    /// 2026-12-20). The standard Arrange and Add Apps buttons sit at about the same tone.
    static let tileFill = Color.primary.opacity(0.05)
}
