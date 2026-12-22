import SwiftUI
import UniformTypeIdentifiers

struct AppPickerView: View {
    let folder: MenuBarFolder
    @Environment(FolderStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var allApps: [DiscoveredApp] = []
    @State private var selectedIDs: Set<String> = []
    @State private var isScanning = true

    private var filteredApps: [DiscoveredApp] {
        if searchText.isEmpty { return allApps }
        return allApps.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    private var existingBundleIDs: Set<String> {
        Set(folder.apps.map { $0.bundleIdentifier })
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Text("Add Apps")
                    .font(.headline)
                Spacer()
                Button("Done") { addSelectedAndClose() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(selectedIDs.isEmpty)
            }
            .padding()

            SearchField(prompt: "Search apps", text: $searchText)
                .padding(.horizontal)
                .padding(.bottom, 8)

            Divider()

            content

            Divider()

            HStack {
                // Action buttons sit at the trailing edge, as in the panel footer.
                Spacer()

                // The scan is a heuristic and never complete: it stops at the depth cap,
                // skips drives the user switched off, and never looks at network shares.
                // The file dialog reaches an app anywhere.
                Button("Choose Apps\u{2026}", action: chooseAppsFromDisk)
                    .buttonStyle(.bordered)
                    // main.swift forces the system accent to the brand red, so a stock
                    // button's label would come out red. Same reason the detail header
                    // puts its controls back on the neutral.
                    .tint(.primary)
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
        .frame(width: 400, height: 500)
        .task {
            let apps = await AppDiscovery.scanInstalledApps()
            guard !Task.isCancelled else { return }
            // An app chosen in the file dialog meanwhile is in the list already.
            allApps = AppDiscovery.adding(allApps, to: apps)
            isScanning = false
        }
    }

    @ViewBuilder
    private var content: some View {
        if isScanning {
            VStack(spacing: 12) {
                // Brandbook 7.12.
                ProgressView()
                    .progressViewStyle(.circular)
                    .scaleEffect(0.7)
                    .tint(.white)
                Text("Looking for apps")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filteredApps.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 36))
                    .foregroundStyle(.tertiary)
                Text(searchText.isEmpty ? "No apps found" : "No apps match \"\(searchText)\"")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                // Brandbook 7.11: help text is .caption .secondary, never .tertiary.
                Text("Use Choose Apps to pick one from anywhere on disk.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List(filteredApps) { app in
                appRow(app)
            }
            .listStyle(.inset)
        }
    }

    @ViewBuilder
    private func appRow(_ app: DiscoveredApp) -> some View {
        let alreadyAdded = existingBundleIDs.contains(app.bundleIdentifier)
        let isSelected = selectedIDs.contains(app.bundleIdentifier)

        HStack(spacing: 10) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.system(size: 13))
                if app.isMenuBarApp {
                    Text("Menu bar app")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background { Capsule().fill(Color.secondary.opacity(0.15)) }
                }
            }

            Spacer()

            if alreadyAdded {
                Text("Added")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            } else if isSelected {
                // A plain checkmark in the text's own colour (Goran, 2026-12-20).
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .onTapGesture { if !alreadyAdded { toggle(app) } }
        .opacity(alreadyAdded ? 0.5 : 1.0)
        // One element that says its name and whether it is picked. The tap is not something
        // VoiceOver can press.
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { if !alreadyAdded { toggle(app) } }
    }

    private func toggle(_ app: DiscoveredApp) {
        if selectedIDs.remove(app.bundleIdentifier) == nil { selectedIDs.insert(app.bundleIdentifier) }
    }

    /// Picked apps go into the list already selected rather than straight into the folder,
    /// so everything in this sheet is added by the one Done button.
    private func chooseAppsFromDisk() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.applicationBundle]
        panel.prompt = "Choose"
        panel.message = "Choose apps to add to this folder"

        guard panel.runModal() == .OK else { return }

        let chosen = panel.urls.compactMap(AppDiscovery.discoveredApp(at:))
        allApps = AppDiscovery.adding(chosen, to: allApps)
        selectedIDs.formUnion(chosen.map(\.id).filter { !existingBundleIDs.contains($0) })

        // A search term that does not match the chosen app would otherwise hide the row
        // the user just picked.
        searchText = ""
    }

    private func addSelectedAndClose() {
        let picked = allApps.filter { selectedIDs.contains($0.bundleIdentifier) }
        let entries = picked.map { app in
            let entry = AppDiscovery.toAppEntry(app)
            // The picker has loaded this icon already; the panel need not load it again.
            AppEntry.cacheIcon(app.icon, at: entry.path)
            return entry
        }
        store.addApps(entries, to: folder)
        dismiss()
    }
}
