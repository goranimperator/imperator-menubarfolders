import SwiftUI

struct FolderDetailView: View {
    @Binding var folder: MenuBarFolder
    @Environment(FolderStore.self) private var store
    @State private var editingName: String = ""
    @State private var isEditingName = false
    /// The folder whose name is being edited. The rename goes to this one, not to whichever
    /// folder is selected when Return is pressed: clicking another folder in the sidebar swaps
    /// `folder` while the field is open, and the text typed for A used to land on B.
    @State private var editingFolderID: UUID?
    @State private var showAppPicker = false
    @State private var showIconPicker = false
    @FocusState private var nameFieldFocused: Bool
    @State private var isArranging = false

    /// The one horizontal inset for every row in this pane: the header, the grid
    /// bar and the grid. Left to each view's own default they drifted a few
    /// points apart and nothing lined up down the left edge.
    static let paneInset: CGFloat = 12

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            gridSettingsBar
            Divider()
            grid
        }
        .onChange(of: folder.id) { _, _ in
            isArranging = false
            // Selecting another folder while the name field is open commits the rename against
            // the folder it was typed for, which is the one it is still holding the id of.
            if isEditingName { commitRename() }
        }
        .onChange(of: folder.apps.isEmpty) { _, empty in
            if empty { isArranging = false }
        }
        .sheet(isPresented: $showAppPicker) {
            AppPickerView(folder: folder)
        }
        .sheet(isPresented: $showIconPicker) {
            IconPickerView(
                selectedIconName: Binding(
                    get: { folder.iconName },
                    set: { newIcon in store.updateIcon(for: folder, iconName: newIcon) }
                ),
                onPasteSVG: { svg in
                    store.updateIcon(for: folder, iconName: "custom", customSVG: svg)
                }
            )
        }
    }

    // MARK: - Header

    @ViewBuilder
    private var header: some View {
        HStack(spacing: 12) {
            // The icon is the control that opens the picker. Its tile is what says it
            // can be clicked; nothing changes under the pointer (brandbook 7.1).
            Button(action: { showIconPicker = true }) {
                if let img = folderPreviewIcon(folder, size: 28) {
                    Image(nsImage: img)
                        .frame(width: 44, height: 44)
                        .background(AppColors.tileFill)
                        .clipShape(.rect(cornerRadius: 10))
                }
            }
            .buttonStyle(PressedButtonStyle())
            .help("Change icon")

            if isEditingName {
                TextField("Name", text: $editingName)
                .onSubmit(commitRename)
                .textFieldStyle(.bordered)
                .textInputBorderShape(.roundedRectangle)
                .font(.system(size: 18, weight: .semibold))
                .focused($nameFieldFocused)
                .onAppear {
                    editingName = folder.name
                    // Focused once the field is in the window (brandbook 19).
                    nameFieldFocused = true
                }
                // Escape keeps the old name (brandbook 19).
                .onExitCommand {
                    isEditingName = false
                    editingFolderID = nil
                }
                // A click anywhere else saves it (brandbook 19).
                .clickAwayEndsEditing()
                // Clicking anywhere else commits too. It used to commit only on Return, so
                // clicking away left the field open with the old name stored.
                .onChange(of: nameFieldFocused) { _, focused in
                    if !focused && isEditingName { commitRename() }
                }
            } else {
                Text(folder.name)
                    .font(.system(size: 18, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    // Brandbook 19: a double click edits the name in place.
                    .onTapGesture(count: 2) {
                        editingName = folder.name
                        editingFolderID = folder.id
                        isEditingName = true
                    }
            }

            Spacer()

            if !folder.apps.isEmpty {
                if isArranging {
                    // The one filled control on screen while arranging, so the
                    // way out is never in doubt.
                    Button(action: { withAnimation(.easeOut(duration: 0.2)) { isArranging = false } }) {
                        Text("Done")
                            .fontWeight(.semibold)
                            .frame(minWidth: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.brand)
                    .help("Stop arranging (Esc)")
                } else {
                    Button(action: { withAnimation(.easeOut(duration: 0.2)) { isArranging = true } }) {
                        Label("Arrange", systemImage: "square.grid.3x3")
                    }
                    // main.swift forces the system accent to the brand red, so
                    // every stock control inherits it. An explicit tint puts this
                    // one back on the neutral the rest of the header uses.
                    .tint(.primary)
                    .help("Move and remove apps. You can also hold an app to start.")
                }
            }

            // The stock macOS button, no style, same as imperator-dock-folder.
            // Bordered prominent in brand red made this the loudest thing here.
            Button(action: { showAppPicker = true }) {
                Label("Add Apps", systemImage: "plus.app")
            }
            .tint(.primary)
        }
        // Even on all four sides. Split horizontal and vertical, the right gap
        // came out larger than the left: the icon and Add Apps are buttons and carry
        // their own chrome, which eats into the leading inset but not the
        // trailing one.
        .padding(Self.paneInset)
    }

    // MARK: - Grid settings

    /// Saves the name when it has something in it and differs from the current one; an empty or
    /// whitespace name is dropped and the old one stays.
    private func commitRename() {
        defer {
            isEditingName = false
            editingFolderID = nil
        }
        guard let id = editingFolderID,
              let target = store.folders.first(where: { $0.id == id }),
              let name = MenuBarFolder.cleanName(editingName),
              name != target.name else { return }
        store.renameFolder(target, to: name)
    }

    private static let columnOptions = [2, 3, 4, 5, 6]
    /// 20 fills a four-column page five rows deep.
    private static let pageOptions = [4, 6, 8, 9, 12, 16, 20]

    /// The whole bar has to fit the pane at its narrowest, so it tries the roomy spacing first and
    /// falls back to a tighter one instead of clipping. The pickers sit left with one gap between
    /// them, and the preview sits at the right edge, never closer than that same gap.
    @ViewBuilder
    private var gridSettingsBar: some View {
        ViewThatFits(in: .horizontal) {
            gridSettingsRow(gap: 20, pickerWidth: 60)
            gridSettingsRow(gap: 12, pickerWidth: 56)
            gridSettingsRow(gap: 8, pickerWidth: 52)
        }
        .padding(.horizontal, Self.paneInset)
        .padding(.vertical, 8)
    }

    private func gridSettingsRow(gap: CGFloat, pickerWidth: CGFloat) -> some View {
        HStack(spacing: gap) {
            labelledPicker(
                "Icon",
                help: "The size of this folder's icon in the menu bar, in points",
                options: MenuBarFolder.iconSizes,
                width: pickerWidth,
                selection: Binding(
                    get: { folder.menuBarIconSize },
                    set: { store.updateIconSize(for: folder, size: $0) }
                )
            )

            labelledPicker(
                "Per row",
                help: "How many apps the panel shows per row",
                options: Self.columnOptions,
                width: pickerWidth,
                selection: Binding(
                    get: { folder.columnsPerRow },
                    set: { store.updateColumns(for: folder, columns: $0) }
                )
            )

            labelledPicker(
                "Per page",
                help: "How many apps one page holds before the grid swipes sideways",
                options: Self.pageOptions,
                width: pickerWidth,
                selection: Binding(
                    get: { folder.itemsPerPage },
                    set: { store.updateItemsPerPage(for: folder, itemsPerPage: $0) }
                )
            )

            Spacer(minLength: gap)

            gridPreview
        }
    }

    @ViewBuilder
    private func labelledPicker(_ title: String, help: String, options: [Int], width: CGFloat,
                                selection: Binding<Int>) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                // Without this the label wrapped to one character per line when
                // the window sat at its minimum width.
                .fixedSize()
            Picker(title, selection: selection) {
                ForEach(options, id: \.self) { n in
                    Text("\(n)").tag(n)
                }
            }
            .labelsHidden()
            .frame(width: width)
            // Same reason as the header buttons: the forced accent would make
            // the number red.
            .tint(.primary)
        }
        .help(help)
    }

    /// The page shape at a glance: filled cells are the slots one page holds,
    /// empty ones the rest of the last row. The filled cells are the window's tile grey,
    /// the empty ones left clear, never brand red (brandbook 7.5).
    private var gridPreview: some View {
        let cols = folder.columnsPerRow
        let rows = Int(ceil(Double(folder.itemsPerPage) / Double(cols)))
        return VStack(spacing: 1.5) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 1.5) {
                    ForEach(0..<cols, id: \.self) { col in
                        let index = row * cols + col
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(index < folder.itemsPerPage
                                  ? AppColors.tileFill
                                  : Color.clear)
                            .frame(width: 8, height: 8)
                    }
                }
            }
        }
        .padding(4)
        .background { RoundedRectangle(cornerRadius: 4)
                .stroke(Color.secondary.opacity(0.3), lineWidth: 1) }
        .help("\(folder.itemsPerPage) apps per page, \(folder.columnsPerRow) per row")
    }

    // MARK: - Grid

    @ViewBuilder
    private var grid: some View {
        if folder.apps.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "app.dashed")
                    .font(.system(size: 36))
                    .foregroundStyle(.tertiary)
                Text("No apps in this folder")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                Button("Add Apps") { showAppPicker = true }
                    .buttonStyle(.bordered)
                    .tint(.primary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            AppGridCarousel(
                apps: folder.apps,
                columns: folder.columnsPerRow,
                itemsPerPage: folder.itemsPerPage,
                isArranging: $isArranging,
                onRemove: { app in store.removeApp(from: folder, app: app) },
                onReorder: { newOrder in store.reorderApps(in: folder, to: newOrder) },
                onSetLabel: { app, label in
                    store.renameApp(in: folder, app: app, to: label ?? "")
                }
            )
            // One carousel per folder, so switching folders starts on page one
            // instead of animating the last folder's icons into this one's.
            .id(folder.id)
        }
    }
}
