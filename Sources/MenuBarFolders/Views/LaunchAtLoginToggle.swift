import AppKit
import SwiftUI
import ServiceManagement

/// What the system last said about the login item. `@State`'s initial value is evaluated every
/// time the view struct is built, which is on every re-render of a parent (a hover, a drag, a page
/// turn), and reading `SMAppService.mainApp.status` there was a call into ServiceManagement on
/// the main thread, made over and over for a value SwiftUI throws away after the first. The view
/// seeds from this instead, and only `refresh()` asks the system.
@MainActor
private enum LoginItem {
    static var cached = SMAppService.mainApp.status == .enabled

    @discardableResult
    static func refresh() -> Bool {
        cached = SMAppService.mainApp.status == .enabled
        return cached
    }
}

struct LaunchAtLoginToggle: View {
    @State private var isEnabled = LoginItem.cached
    @State private var isHovered = false

    /// Where the switch sits. In the sidebar the label stays left and the switch
    /// goes to the right edge, the same as every other row in that column; in the
    /// panel footer the two sit together on the left beside Settings, About and
    /// Quit, which is where the brand book puts them.
    enum Layout { case together, spread }
    var layout: Layout = .together

    /// Registers or unregisters when the switch is clicked, in the setter rather than in an
    /// `onChange`. The state is also re-read from the system below, and that assignment would
    /// make an `onChange` call `register()` or `unregister()` again on an item that is already
    /// in that state.
    private var binding: Binding<Bool> {
        Binding(
            get: { isEnabled },
            set: { newValue in
                isEnabled = newValue
                do {
                    if newValue { try SMAppService.mainApp.register() }
                    else { try SMAppService.mainApp.unregister() }
                } catch {
                    isEnabled = LoginItem.refresh()
                }
                LoginItem.cached = isEnabled
            }
        )
    }

    var body: some View {
        HStack(spacing: 6) {
            Text("Open at Login")
                .font(.caption)
            if layout == .spread { Spacer(minLength: 4) }
            // The shared switch, so a style change is made once. It carries no fixed
            // frame and no cursor modifier: the macOS 27 switch claims 54x24pt in
            // layout and scaleEffect does not change the size it claims, so a frame
            // only clipped the hit area, and the pointer stays the system arrow.
            // Only the spread layout bleeds the drawn edge onto the margin; the
            // footer keeps the switch where it has always been.
            BrandSwitch(title: "Open at Login", isOn: binding, bleed: layout == .spread)
        }
        .opacity(isHovered ? 1.0 : 0.45)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { isHovered = $0 }
        // The state was read once, when the view was created. The sidebar copy lives as long as
        // the settings window, and the login item can change meanwhile: from System Settings
        // under Login Items, or from the panel's own toggle. Read it again whenever the view
        // appears and whenever the app becomes active, so the switch shows what is true.
        .onAppear { isEnabled = LoginItem.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isEnabled = LoginItem.refresh()
        }
    }
}
