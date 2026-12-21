import SwiftUI

struct ContentView: View {
    @Environment(FolderStore.self) private var store
    @State private var selectedFolder: MenuBarFolder?
    @State private var showNewFolderSheet = false

    var body: some View {
        HSplitView {
            sidebar
                .frame(minWidth: 200, idealWidth: 240, maxWidth: 300)

            detail
                .frame(minWidth: 500)
        }
        .frame(minWidth: 740, minHeight: 500)
        .sheet(isPresented: $showNewFolderSheet) {
            NewFolderSheet { name, iconName in
                store.createFolder(name: name, iconName: iconName)
                if let created = store.folders.last {
                    selectedFolder = created
                }
            }
        }
        // A folder's panel asked for its folder: show it, then clear the request.
        .onAppear(perform: showRequestedFolder)
        .onChange(of: store.folderToShowInSettings) { _, _ in showRequestedFolder() }
        .onChange(of: store.folders) { _, newFolders in
            if let sel = selectedFolder,
               !newFolders.contains(where: { $0.id == sel.id }) {
                selectedFolder = newFolders.first
            }
        }
    }

    private func showRequestedFolder() {
        guard let id = store.folderToShowInSettings else { return }
        store.folderToShowInSettings = nil
        if let folder = store.folders.first(where: { $0.id == id }) { selectedFolder = folder }
    }

    @ViewBuilder
    private var sidebar: some View {
        VStack(spacing: 0) {
            // No app name heading here: the window title bar already carries it.
            // Saving is off for the run when folders.json could not be read or copied. The alert
            // at launch is the only other word of it, and every create and rename afterwards
            // would look as if it worked and be gone at the next launch.
            if store.savingBlocked {
                // The book's error colour and small size (brandbook 2, 3.2): brand red
                // text is too dark to read on this window.
                Text("Changes are not being saved. folders.json could not be read.")
                    .font(.caption)
                    .foregroundStyle(AppColors.error)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Divider()
            }
            FolderListView(selectedFolder: $selectedFolder)
                .frame(maxHeight: .infinity)

            Divider()

            HStack {
                Button(action: { showNewFolderSheet = true }) {
                    SidebarActionLabel(systemImage: "folder.badge.plus", title: "Add Folder")
                }
                .buttonStyle(PressedButtonStyle())
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)

            Divider()

            // Everything that is set once and left alone, folded under one header
            // at the bottom: the drive scan, the update check and Open at Login.
            SidebarSettingsView()
        }
        // No background of its own: imperator-dock-folder lets the window's own
        // dark ground through. controlBackgroundColor lifted the sidebar to a
        // lighter grey, which the brand pill then sat on instead of the dark.
    }

    @ViewBuilder
    private var detail: some View {
        if let folder = selectedFolder ?? store.folders.first {
            FolderDetailView(folder: binding(for: folder))
        } else {
            VStack(spacing: 12) {
                Image(systemName: "menubar.rectangle")
                    .font(.system(size: 48))
                    .foregroundStyle(.tertiary)
                Text("Create your first folder")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Button("Add Folder") { showNewFolderSheet = true }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.brand)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func binding(for folder: MenuBarFolder) -> Binding<MenuBarFolder> {
        Binding(
            get: { store.folders.first(where: { $0.id == folder.id }) ?? folder },
            set: { _ in }
        )
    }
}

struct NewFolderSheet: View {
    let onCreate: (String, String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var iconName = "folder"
    @State private var showIconPicker = false

    var body: some View {
        VStack(spacing: 16) {
            Text("New Folder")
                .font(.headline)

            HStack(spacing: 12) {
                Button(action: { showIconPicker = true }) {
                    if let img = FolderIcons.previewImage(named: iconName, size: 24) {
                        Image(nsImage: img)
                            .frame(width: 36, height: 36)
                            .background(AppColors.tileFill)
                            .clipShape(.rect(cornerRadius: 8))
                    }
                }
                .buttonStyle(PressedButtonStyle())
                .help("Change icon")

                TextField("Folder name", text: $name)
                    .textFieldStyle(.bordered)
                    .textInputBorderShape(.roundedRectangle)
            }

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Create") {
                    guard let clean = MenuBarFolder.cleanName(name) else { return }
                    onCreate(clean, iconName)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(MenuBarFolder.cleanName(name) == nil)
            }
        }
        .padding(20)
        .frame(width: 340)
        .sheet(isPresented: $showIconPicker) {
            IconPickerView(selectedIconName: $iconName)
        }
    }
}
