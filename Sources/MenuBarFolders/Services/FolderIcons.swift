import AppKit

/// The folder icons: Apple's SF Symbols (brandbook 7.21), or an SVG the user pasted.
/// Goran moved the app off Lucide on 2026-12-20, so the built-in set is drawn by the
/// system and carries no third-party notice.
enum FolderIcons {
    /// The built-in icons, in the picker's order.
    static let symbols: [String] = [
        "folder", "folder.fill", "doc", "doc.text", "envelope",
        "message", "text.bubble", "phone", "bell", "music.note",
        "headphones", "camera", "video", "photo", "play",
        "mic", "chevron.left.forwardslash.chevron.right", "terminal", "arrow.triangle.branch", "ladybug",
        "cylinder", "gearshape", "wrench.adjustable", "shield", "lock",
        "key", "bolt", "cpu", "internaldrive", "house",
        "magnifyingglass", "line.3.horizontal", "square.grid.2x2", "square.3.layers.3d", "shippingbox",
        "archivebox", "star", "heart", "circle", "square",
        "triangle", "hexagon", "diamond", "crown", "sun.max",
        "moon", "cloud", "flame", "snowflake", "tree",
        "arrow.right", "arrow.left", "arrow.up", "arrow.down", "arrow.up.and.down.and.arrow.left.and.right",
        "arrow.up.right.square", "arrow.down.circle", "arrow.up.circle", "person", "person.2",
        "globe", "square.and.arrow.up", "briefcase", "calendar", "clock",
        "creditcard", "chart.bar", "chart.pie", "chart.line.uptrend.xyaxis", "display",
        "laptopcomputer", "iphone", "ipad", "wifi", "antenna.radiowaves.left.and.right",
        "battery.100", "power", "paintpalette", "pencil.tip", "paintbrush",
        "scissors", "textformat", "paintbrush.pointed", "book.closed", "book",
        "graduationcap", "atom", "flask", "map", "mappin",
        "safari", "airplane", "tram", "cart", "bag",
        "tag", "gift", "storefront", "waveform.path.ecg", "heart.text.square",
        "stethoscope", "airplane.departure", "trophy", "sailboat", "cup.and.saucer",
        "fork.knife", "gamecontroller", "sparkles", "wand.and.stars", "target",
        "flag", "bookmark", "link", "paperclip", "trash",
        "eye", "checkmark", "xmark", "plus", "minus",
        "info.circle", "exclamationmark.triangle", "questionmark.circle", "arrow.clockwise", "slider.horizontal.3",
        "line.3.horizontal.decrease.circle", "arrow.up.left.and.arrow.down.right", "arrow.down.right.and.arrow.up.left", "square.grid.3x3", "list.bullet",
        "command", "number", "at", "paperplane", "tray",
        "clipboard", "square.and.arrow.down", "printer",
    ]

    /// The Lucide names folders were saved with before the move, and the symbol each one
    /// became. A folder read with one of these is given the symbol (`MenuBarFolder`), and
    /// the picker's search still finds a symbol by its old name.
    static let formerNames: [String: String] = [
        "folder-open": "folder.fill", "file": "doc", "file-text": "doc.text",
        "mail": "envelope", "message-circle": "message", "message-square": "text.bubble",
        "music": "music.note", "image": "photo", "code": "chevron.left.forwardslash.chevron.right",
        "git-branch": "arrow.triangle.branch", "bug": "ladybug", "database": "cylinder",
        "settings": "gearshape", "wrench": "wrench.adjustable", "zap": "bolt",
        "hard-drive": "internaldrive", "home": "house", "search": "magnifyingglass",
        "menu": "line.3.horizontal", "layout-grid": "square.grid.2x2", "layers": "square.3.layers.3d",
        "box": "shippingbox", "package": "archivebox", "sun": "sun.max",
        "tree-pine": "tree", "arrow-right": "arrow.right", "arrow-left": "arrow.left",
        "arrow-up": "arrow.up", "arrow-down": "arrow.down", "move": "arrow.up.and.down.and.arrow.left.and.right",
        "external-link": "arrow.up.right.square", "download": "arrow.down.circle", "upload": "arrow.up.circle",
        "user": "person", "users": "person.2", "share": "square.and.arrow.up",
        "credit-card": "creditcard", "bar-chart": "chart.bar", "pie-chart": "chart.pie",
        "trending-up": "chart.line.uptrend.xyaxis", "monitor": "display", "laptop": "laptopcomputer",
        "smartphone": "iphone", "tablet": "ipad", "bluetooth": "antenna.radiowaves.left.and.right",
        "battery": "battery.100", "palette": "paintpalette", "pen-tool": "pencil.tip",
        "brush": "paintbrush", "type": "textformat", "figma": "paintbrush.pointed",
        "book": "book.closed", "book-open": "book", "graduation-cap": "graduationcap",
        "flask-conical": "flask", "map-pin": "mappin", "compass": "safari",
        "plane": "airplane", "train": "tram", "shopping-cart": "cart",
        "shopping-bag": "bag", "store": "storefront", "activity": "waveform.path.ecg",
        "heart-pulse": "heart.text.square", "rocket": "airplane.departure", "anchor": "sailboat",
        "coffee": "cup.and.saucer", "pizza": "fork.knife", "gamepad-2": "gamecontroller",
        "wand": "wand.and.stars", "check": "checkmark", "x": "xmark",
        "info": "info.circle", "alert-triangle": "exclamationmark.triangle", "help-circle": "questionmark.circle",
        "refresh-cw": "arrow.clockwise", "sliders": "slider.horizontal.3", "filter": "line.3.horizontal.decrease.circle",
        "maximize": "arrow.up.left.and.arrow.down.right", "minimize": "arrow.down.right.and.arrow.up.left", "grid": "square.grid.3x3",
        "list": "list.bullet", "hash": "number", "at-sign": "at",
        "send": "paperplane", "inbox": "tray", "save": "square.and.arrow.down",
        // Not a Lucide name: 1.2.0.0 saved this misspelling for a folder that had "activity".
        "waveform.fileSystemPath.ecg": "waveform.path.ecg",
    ]

    /// The symbol a stored icon name stands for: a symbol as it is, an old name translated.
    static func symbolName(for stored: String) -> String {
        formerNames[stored] ?? stored
    }

    /// What the picker's search matches for `symbol`: its own name and its old one.
    static func searchTerms(for symbol: String) -> [String] {
        [symbol] + (oldNames[symbol] ?? [])
    }

    /// `formerNames` turned around once, so a keystroke in the search does not walk every
    /// old name for every symbol.
    private static let oldNames: [String: [String]] = Dictionary(grouping: formerNames, by: \.value)
        .mapValues { $0.map(\.key) }

    private static var cache: [String: NSImage] = [:]

    /// The symbol as a template image for the menu bar and the row glyphs.
    static func statusBarImage(named name: String, size: CGFloat = 18) -> NSImage? {
        let key = "\(name)-status-\(size)"
        if let cached = cache[key] { return cached }
        guard let image = symbolImage(name, size: size, color: nil) else { return nil }
        cache[key] = image
        return image
    }

    /// The symbol tinted with `color`, for the picker and the detail header.
    static func previewImage(named name: String, size: CGFloat = 24, color: NSColor = .white) -> NSImage? {
        let key = "\(name)-preview-\(size)-\(colorKey(color))"
        if let cached = cache[key] { return cached }
        guard let image = symbolImage(name, size: size, color: color) else { return nil }
        cache[key] = image
        return image
    }

    /// A symbol in a `size` by `size` image, its drawn part fitted inside the 2-unit
    /// margin of a 24-unit box, where the old icons sat, so the menu bar sizes (12 to
    /// 22pt) keep their look. A symbol's image is as tall as a line of text, with empty
    /// space above and below the glyph: fitted whole, it came out small (Goran,
    /// 2026-12-20), so the glyph's own bounds are measured and fitted instead.
    private static func symbolImage(_ name: String, size: CGFloat, color: NSColor?) -> NSImage? {
        let symbolName = symbolName(for: name)
        let configuration = NSImage.SymbolConfiguration(pointSize: size, weight: .regular)
        guard let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) else { return nil }
        let ink = inkBounds(of: symbol, key: "\(symbolName)-\(size)")
        return fitted(symbol, part: ink, size: size, margin: size * 2 / 24, color: color)
    }

    /// `part` of `source` in a `size` square, `margin` from its edges and centred, its shape kept.
    /// `nonisolated`, so the drawing handler is too: AppKit calls an image's drawing handler on whatever thread draws the image (NSImage.h), and a handler formed in main actor code traps off the main thread.
    nonisolated private static func fitted(_ source: NSImage, part: NSRect, size: CGFloat, margin: CGFloat, color: NSColor?) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let box = rect.insetBy(dx: margin, dy: margin)
            let scale = min(box.width / part.width, box.height / part.height)
            let drawn = NSSize(width: part.width * scale, height: part.height * scale)
            source.draw(in: NSRect(x: box.midX - drawn.width / 2, y: box.midY - drawn.height / 2,
                                   width: drawn.width, height: drawn.height),
                        from: part, operation: .sourceOver, fraction: 1)
            if let color {
                color.setFill()
                rect.fill(using: .sourceIn)
            }
            return true
        }
        image.isTemplate = color == nil
        return image
    }

    private static var inkCache: [String: NSRect] = [:]

    /// The part of `symbol` that is drawn, in the image's own points: the box around every
    /// pixel that is not transparent, found on a bitmap at four times the size.
    private static func inkBounds(of symbol: NSImage, key: String) -> NSRect {
        if let cached = inkCache[key] { return cached }
        let full = NSRect(origin: .zero, size: symbol.size)
        let scale: CGFloat = 4
        let width = Int((symbol.size.width * scale).rounded(.up))
        let height = Int((symbol.size.height * scale).rounded(.up))
        guard width > 0, height > 0,
              let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let data = rep.bitmapData else { return full }
        rep.size = symbol.size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        symbol.draw(in: full)
        NSGraphicsContext.restoreGraphicsState()
        var minX = width, minY = height, maxX = -1, maxY = -1
        for y in 0..<height {
            let row = data + y * rep.bytesPerRow
            for x in 0..<width where row[x * 4 + 3] > 12 {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= 0 else { return full }
        // The bitmap's rows run from the top, the image's points from the bottom.
        let ink = NSRect(x: CGFloat(minX) / scale,
                         y: symbol.size.height - CGFloat(maxY + 1) / scale,
                         width: CGFloat(maxX - minX + 1) / scale,
                         height: CGFloat(maxY - minY + 1) / scale)
        inkCache[key] = ink
        return ink
    }

    /// Pasted SVGs, kept apart from the built-in icons. A row that redraws on hover used to decode
    /// its SVG again and hand SwiftUI a new image each time, which showed as a flash. A markup that
    /// does not decode is remembered too, or each redraw would try it again. The images are shared,
    /// so callers must not change their `size` or `isTemplate`.
    ///
    /// A folder's icon is keyed by the folder and its markup's length, never by the markup: a
    /// pasted SVG can carry a megabyte of base64, and hashing it on every lookup cost as much as
    /// drawing it. `FolderStore` forgets a folder's entries when its icon or size changes or the
    /// folder goes. The icon picker's previews, one per keystroke, are drawn without the cache.
    /// When it is full, the entry used longest ago goes, so the icons on screen keep their image.
    private struct CustomKey: Hashable {
        let kind: String
        let size: CGFloat
        let color: String
        let folder: UUID
        let length: Int
    }
    private struct CustomEntry {
        let image: NSImage?
        var lastUse: Int
    }
    private static var customCache: [CustomKey: CustomEntry] = [:]
    private static var useCount = 0
    private static let customCacheLimit = 48

    private static func cachedCustom(_ key: CustomKey, make: () -> NSImage?) -> NSImage? {
        useCount += 1
        if var hit = customCache[key] {
            hit.lastUse = useCount
            customCache[key] = hit
            return hit.image
        }
        let image = make()
        if customCache.count >= customCacheLimit,
           let victim = customCache.min(by: { $0.value.lastUse < $1.value.lastUse })?.key {
            customCache.removeValue(forKey: victim)
        }
        customCache[key] = CustomEntry(image: image, lastUse: useCount)
        return image
    }

    /// Drops every image of `folder`'s pasted SVG.
    static func forgetCustomIcons(of folder: UUID) {
        customCache = customCache.filter { $0.key.folder != folder }
    }

    /// Two colors that look the same share a key; dynamic colors are resolved to sRGB first.
    private static func colorKey(_ color: NSColor) -> String {
        guard let c = color.usingColorSpace(.sRGB) else { return color.description }
        return "\(c.redComponent),\(c.greenComponent),\(c.blueComponent),\(c.alphaComponent)"
    }

    static func statusBarImageFromSVG(_ svg: String, folder: UUID, size: CGFloat = 18) -> NSImage? {
        let key = CustomKey(kind: "status", size: size, color: "", folder: folder, length: svg.utf8.count)
        return cachedCustom(key) { svgImage(svg, size: size, color: nil) }
    }

    static func previewImageFromSVG(_ svg: String, folder: UUID, size: CGFloat = 24, color: NSColor = .white) -> NSImage? {
        let key = CustomKey(kind: "preview", size: size, color: colorKey(color), folder: folder, length: svg.utf8.count)
        return cachedCustom(key) { svgImage(svg, size: size, color: color) }
    }

    /// A preview of markup that belongs to no folder yet, the icon picker's: drawn every time.
    static func makePreviewImage(_ svg: String, size: CGFloat, color: NSColor) -> NSImage? {
        svgImage(svg, size: size, color: color)
    }

    /// Pasted markup in a `size` square: a template for the menu bar without a `color`, tinted with
    /// one. The picker's preview and the menu bar both come through here, so the picker never
    /// offers an icon the menu bar cannot draw.
    private static func svgImage(_ svg: String, size: CGFloat, color: NSColor?) -> NSImage? {
        guard let drawing = decoded(svg), drawing.size.width > 0, drawing.size.height > 0 else { return nil }
        return fitted(drawing, part: NSRect(origin: .zero, size: drawing.size), size: size, margin: 0, color: color)
    }

    /// The drawing macOS reads in `text`. When it cannot read the whole paste, it is given the `<svg>`
    /// element alone: markup copied from a page often comes with the page's own tags around it.
    private static func decoded(_ text: String) -> NSImage? {
        let markup = text.replacingOccurrences(of: "currentColor", with: "#000")
        if let whole = NSImage(data: Data(markup.utf8)) { return whole }
        guard let start = markup.range(of: "<svg"),
              let end = markup.range(of: "</svg>", options: .backwards),
              start.lowerBound < end.lowerBound else { return nil }
        return NSImage(data: Data(markup[start.lowerBound..<end.upperBound].utf8))
    }
}

/// The folder's menu bar glyph as a template image, so it takes whatever foreground
/// colour it is drawn in. The popover header uses the same glyph as the status item,
/// the way imperator-widget-clock and the other popover apps do.
func folderStatusIcon(_ folder: MenuBarFolder, size: CGFloat = 16) -> NSImage? {
    if let svg = folder.customSVG, let img = FolderIcons.statusBarImageFromSVG(svg, folder: folder.id, size: size) {
        return img
    }
    return FolderIcons.statusBarImage(named: folder.iconName, size: size)
        ?? FolderIcons.statusBarImage(named: "folder", size: size)
}

func folderPreviewIcon(_ folder: MenuBarFolder, size: CGFloat = 24) -> NSImage? {
    if let svg = folder.customSVG, let img = FolderIcons.previewImageFromSVG(svg, folder: folder.id, size: size) {
        return img
    }
    return FolderIcons.previewImage(named: folder.iconName, size: size)
        ?? FolderIcons.previewImage(named: "folder", size: size)
}
