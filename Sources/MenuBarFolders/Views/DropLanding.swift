import AppKit
import ObjectiveC

/// Lands a dropped icon in its slot, instead of leaving it where the pointer let go.
///
/// Measured on macOS 27.3: on a drop, SwiftUI's reorder asks AppKit to animate the
/// drag image to its destination (`animatesToDestination` is already true) but leaves
/// the image's frame where the pointer let go. For the 0.3 s of that animation the
/// image stands still over an empty slot, and then the icon appears in its slot with
/// a jump. Given the slot's frame instead, AppKit glides the image into the slot in
/// the same 0.3 s.
///
/// SwiftUI takes the drop in a private view of its own, which no public API reaches,
/// so its `performDragOperation(_:)` is wrapped at runtime. SwiftUI's own runs first
/// and calls the grid's move, which sets `target`; then the image gets the slot's
/// frame. If a later macOS renames the view, nothing is wrapped and a drop lands as
/// it did before, with the jump.
enum DropLanding {
    /// The centre of the slot the dropped item moves to, in its window's coordinates.
    /// The grid's move sets it during the drop, and the drop uses it once.
    static var target: NSPoint?
    private static var wrapped: Set<ObjectIdentifier> = []

    /// Wraps the drop of SwiftUI's drop views in `window`, once per class.
    static func prepare(_ window: NSWindow?) {
        guard let root = window?.contentView else { return }
        for view in dropViews(in: root) {
            wrap(type(of: view))
        }
    }

    private static func dropViews(in view: NSView) -> [NSView] {
        var found: [NSView] = []
        if !view.registeredDraggedTypes.isEmpty,
           String(describing: type(of: view)).contains("DraggingDestination") {
            found.append(view)
        }
        for subview in view.subviews {
            found += dropViews(in: subview)
        }
        return found
    }

    private static func wrap(_ viewClass: AnyClass) {
        let selector = #selector(NSDraggingDestination.performDragOperation(_:))
        guard !wrapped.contains(ObjectIdentifier(viewClass)),
              let method = class_getInstanceMethod(viewClass, selector) else { return }
        wrapped.insert(ObjectIdentifier(viewClass))
        typealias Perform = @convention(c) (AnyObject, Selector, NSDraggingInfo) -> Bool
        let original = unsafeBitCast(method_getImplementation(method), to: Perform.self)
        let wrapper: @convention(block) (AnyObject, NSDraggingInfo) -> Bool = { view, info in
            let accepted = original(view, selector, info)
            MainActor.assumeIsolated {
                land(info, in: view as? NSView, accepted: accepted)
            }
            return accepted
        }
        class_replaceMethod(viewClass, selector, imp_implementationWithBlock(wrapper), method_getTypeEncoding(method))
    }

    private static func land(_ info: NSDraggingInfo, in view: NSView?, accepted: Bool) {
        defer { target = nil }
        guard accepted, info.animatesToDestination, let view, let target else { return }
        let center = view.convert(target, from: nil)
        info.enumerateDraggingItems(options: [], for: view, classes: [NSPasteboardItem.self],
                                    searchOptions: [:]) { item, _, _ in
            var frame = item.draggingFrame
            frame.origin = NSPoint(x: center.x - frame.width / 2, y: center.y - frame.height / 2)
            item.draggingFrame = frame
        }
    }
}

/// A weak reference to an AppKit view, for a SwiftUI view that has to turn a point of
/// its own into window coordinates.
final class ViewAnchor {
    weak var view: NSView?
}
