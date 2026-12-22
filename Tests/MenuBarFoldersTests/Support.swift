import AppKit
import Foundation
@testable import MenuBarFolders

/// A new empty directory for one test. Never the app's own data.
func scratchDirectory() throws -> URL {
    let dir = FileManager.default.temporaryDirectory.appending(path: "MenuBarFoldersTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir
}

/// One folder as folders.json holds it.
func folderJSON(name: String = "A", icon: String = "folder", hidden: Bool = false, extra: String = "") -> String {
    #"{"id":"\#(UUID().uuidString)","name":"\#(name)","iconName":"\#(icon)","apps":[],"order":0,"isHidden":\#(hidden)\#(extra)}"#
}

func decodeFolder(_ json: String) throws -> MenuBarFolder {
    try JSONDecoder().decode(MenuBarFolder.self, from: Data(json.utf8))
}

/// The box around what `image` draws in a square of `side` pixels, or nil when it draws nothing.
func drawnBox(of image: NSImage, side: Int = 72) -> CGRect? {
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
                                     samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                     bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
    NSGraphicsContext.restoreGraphicsState()
    var box = CGRect.null
    for y in 0..<side {
        for x in 0..<side where (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.05 {
            box = box.union(CGRect(x: x, y: y, width: 1, height: 1))
        }
    }
    return box.isNull ? nil : box
}
