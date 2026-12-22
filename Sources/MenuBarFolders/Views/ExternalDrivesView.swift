import SwiftUI

/// The external-drive scan, at the top of the settings sidebar: a master switch, then one
/// row per mounted drive.
///
/// The list refreshes on mount and unmount, because a drive's row is the only place its name
/// appears and pulling the cable is exactly when that row goes away.
struct ExternalDrivesView: View {

    private let settings = VolumeScanSettings()
    @State private var scanEnabled = VolumeScanSettings().scanExternalDrives
    @State private var drives: [ExternalDrive] = []
    /// What the switches were set to here. The stored choices tell no view that they changed.
    @State private var scanned: [ExternalDrive.ID: Bool] = [:]
    @State private var search: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            row(title: "Scan drives for apps", isOn: scanBinding)
                .help("Look for apps on mounted external drives")

            if scanEnabled {
                ForEach(drives) { drive in
                    let title = drive.title(among: drives)
                    row(title: title, isOn: driveBinding(drive))
                        .padding(.leading, 12)
                        .help("Scan \(title) for apps")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear(perform: reloadDrives)
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didMountNotification)) { _ in
            reloadDrives()
        }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didUnmountNotification)) { _ in
            reloadDrives()
        }
    }

    @ViewBuilder
    private func row(title: String, isOn: Binding<Bool>) -> some View {
        // No gap of its own: the switch's layout box leaves 24pt beside what it draws, and with a gap
        // on top the title was cut short in the narrowest sidebar.
        HStack(spacing: 0) {
            // The secondary foreground keeps it quieter than the folders below.
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer(minLength: 0)

            BrandSwitch(title: title, isOn: isOn)
        }
        .frame(height: 16)   // the switch keeps a 24pt layout height (7.2)
    }

    private var scanBinding: Binding<Bool> {
        Binding(
            get: { scanEnabled },
            set: { newValue in
                scanEnabled = newValue
                settings.scanExternalDrives = newValue
            }
        )
    }

    private func driveBinding(_ drive: ExternalDrive) -> Binding<Bool> {
        Binding(
            get: { scanned[drive.id] ?? settings.isScanned(drive) },
            set: { shouldScan in
                scanned[drive.id] = shouldScan
                settings.setScanned(shouldScan, for: drive)
            }
        )
    }

    private func reloadDrives() {
        // Two drives going at once start two searches, and the slower, older one must not have
        // the last word.
        search?.cancel()
        search = Task {
            let found = await ExternalDrive.mounted()
            if !Task.isCancelled { drives = found }
        }
    }
}
