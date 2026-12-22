import SwiftUI

/// Check for updates, last in the settings window sidebar, after the drive scan and
/// Open at Login (brandbook 6.4's order). Two lines: the switch, then what the last
/// check found and the Check Now button. An update that is waiting takes a third, for its
/// buttons.
///
/// The row repeats the drive scan's shape: caption label, the shared switch, the
/// 20pt margin. The buttons are plain text in `PressedButtonStyle` (brandbook 7.1),
/// full strength, dimmed only while pressed.
struct UpdateCheckerView: View {
    @State private var checker = UpdateChecker.shared
    @AppStorage(UpdateChecker.enabledKey) private var checkForUpdates = true

    var body: some View {
        // The status line sits one row gap under the switch, the same 12pt as between
        // any two options, so the two lines read as two rows of the same list. It was
        // 3pt, imperator-dock-folder's title-to-fine-print gap, which made them look
        // like one cramped row beside the evenly spaced ones around it.
        VStack(alignment: .leading, spacing: SidebarSettingsView.rowGap) {
            HStack(spacing: 6) {
                Text("Check for updates")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                BrandSwitch(title: "Check for updates", isOn: $checkForUpdates)
            }
            .frame(height: 16)   // the switch keeps a 24pt layout height (7.2)
            // On the switch row only. On the whole block it also covered Check
            // Now, which works with the switch off, under a tooltip that talks
            // about a daily check that is not running.
            .help("Check GitHub once a day for a newer version")

            if let update = checker.available {
                // The text on a line of its own: beside two buttons it was cut short at the
                // sidebar's usual width, and at its narrowest the buttons broke mid-word.
                status
                HStack(spacing: 8) {
                    Spacer(minLength: 0)
                    textButton("Download") { UpdateChecker.open(update.page) }
                    checkNow
                }
            } else {
                HStack(spacing: 8) {
                    status
                    Spacer(minLength: 4)
                    checkNow
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // Both directions: switching on checks if one is due, switching off
        // stops the hourly tick and clears an update row left by a check the
        // user has just turned off.
        .onChange(of: checkForUpdates) { _, _ in
            checker.refreshSchedule()
        }
    }

    /// Brandbook 3.2: small text is .caption, never .caption2, and never .tertiary at that size.
    private var status: some View {
        Text(checker.statusText)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(2)
            // Takes the height it needs. After the one-line "Checking" it was cut short instead
            // of wrapping.
            .fixedSize(horizontal: false, vertical: true)
    }

    private var checkNow: some View {
        textButton("Check Now") { Task { await checker.check() } }
            .disabled(checker.status == .checking)
    }

    private func textButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
        }
        .buttonStyle(PressedButtonStyle())
    }
}
