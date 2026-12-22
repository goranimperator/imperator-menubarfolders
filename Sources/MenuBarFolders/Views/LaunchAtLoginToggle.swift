import SwiftUI

/// The panel footer's Open at Login: the label, then the switch, 8pt apart as drawn.
struct LaunchAtLoginToggle: View {
    private let login = LaunchAtLogin.shared

    var body: some View {
        let isOn = login.isEnabled
        HStack(spacing: 8) {
            Text("Open at Login")
                .font(.caption)
            // A binding with an action, never onChange: the switch writes only on a click.
            Toggle("Open at Login", isOn: Binding(get: { isOn }, set: { login.set($0) }))
                .toggleStyle(.switch)
                .scaleEffect(0.55, anchor: .leading)   // drawn from the label's side (7.2)
                .tint(AppColors.brand)
                .labelsHidden()
        }
        .frame(height: 16)   // the switch keeps a 24pt layout height (7.2)
        // Login Items can change in System Settings: read macOS again whenever it shows.
        // An app already in front does not activate again, so the panel reads here too.
        .onAppear { login.refresh() }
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
    }
}
