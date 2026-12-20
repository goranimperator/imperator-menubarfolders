import Observation
import ServiceManagement
import SwiftUI

/// The login item behind both Open at Login switches, the panel footer's and the
/// sidebar's (brandbook 7.2). One value for the whole app, read from macOS whenever a
/// switch shows.
@MainActor
@Observable
final class LaunchAtLogin {
    static let shared = LaunchAtLogin()

    private(set) var isEnabled = SMAppService.mainApp.status == .enabled

    func refresh() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    /// The click, and the only path that writes.
    func set(_ enabled: Bool) {
        isEnabled = enabled   // the switch follows the click at once
        let service = SMAppService.mainApp
        do {
            if enabled { try service.register() } else { try service.unregister() }
        } catch {}
        // A login item switched off in System Settings needs the user's approval there.
        if enabled, service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        refresh()   // what macOS did, not what was asked
    }
}

/// The panel footer's Open at Login: the label, then the switch, 8pt apart as drawn.
struct LaunchAtLoginToggle: View {
    private let login = LaunchAtLogin.shared

    var body: some View {
        let isOn = login.isEnabled
        HStack(spacing: 8) {
            Text("Open at Login")
                .font(.caption)
            // A binding with an action, never onChange: the switch writes only on a click.
            Toggle("", isOn: Binding(get: { isOn }, set: { login.set($0) }))
                .toggleStyle(.switch)
                .scaleEffect(0.55, anchor: .leading)   // drawn from the label's side (7.2)
                .tint(AppColors.brand)
                .labelsHidden()
        }
        .frame(height: 16)   // the switch keeps a 24pt layout height (7.2)
        // Login Items can change in System Settings: read macOS again whenever it shows.
        .onAppear { login.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            login.refresh()
        }
    }
}

/// The sidebar's Open at Login: a row like the others in that column, the label at the
/// left and the switch at the row's end, on the same value as the footer's switch.
struct LaunchAtLoginRow: View {
    private let login = LaunchAtLogin.shared

    var body: some View {
        let isOn = login.isEnabled
        HStack(spacing: 6) {
            Text("Open at Login")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 4)
            BrandSwitch(title: "Open at Login", isOn: Binding(get: { isOn }, set: { login.set($0) }))
        }
        .frame(height: 16)   // the switch keeps a 24pt layout height (7.2)
        .onAppear { login.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            login.refresh()
        }
    }
}
