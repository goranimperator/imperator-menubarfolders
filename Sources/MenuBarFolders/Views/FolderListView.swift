import SwiftUI

struct FolderListView: View {
    @Binding var selectedFolder: MenuBarFolder?
    @Environment(FolderStore.self) private var store
    @State private var showDeleteAlert = false
    @State private var folderToDelete: MenuBarFolder?
    /// The folder whose name is being edited, by id: a folder value would be the one from before the
    /// last save.
    @State private var editingFolderID: UUID?
    @State private var editedName = ""
    @FocusState private var isRenameFieldFocused: Bool

    /// Brandbook 7.18, the house settle, for the VoiceOver moves.
    private static let settle = Animation.spring(response: 0.32, dampingFraction: 0.8)
    /// Where each row sits, so a dropped row glides into its place (`DropLanding`).
    @State private var rowFrames = RowFrames<UUID>()

    /// Whitespace around a row's fill: at the sidebar edges and between rows.
    private static let gap: CGFloat = 8
    /// Where the row's content sits, matching the rows below the list.
    private static let contentMargin: CGFloat = 20
    /// Vertical padding inside the fill. 12, not dock-folder's 6: this sidebar is
    /// taller and the rows would otherwise crowd the controls under them.
    private static let contentPaddingY: CGFloat = 12
    /// Grip to glyph to name on the left, and eye to trash on the right.
    private static let itemGap: CGFloat = 10

    var body: some View {
        // Apple's own drag to reorder (brandbook 7.18): `.reorderable()` on the rows and
        // `.reorderContainer(for:)` on the stack. The row you grab lifts, the others
        // slide out of its way, and SwiftUI hands over the move once, on the drop. A
        // click that does not move still reaches the row and the eye and trash in it.
        ScrollView {
            VStack(spacing: 0) {
                ForEach(store.folders) { folder in
                    folderRow(folder)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { rowFrames.byID[folder.id] = $0 }
                        .accessibilityAction(named: "Move Up") { move(folder, by: -1) }
                        .accessibilityAction(named: "Move Down") { move(folder, by: 1) }
                }
                .reorderable()
            }
            .padding(.vertical, Self.gap / 2)
            .reorderContainer(for: MenuBarFolder.self, isEnabled: store.folders.count > 1 && editingFolderID == nil) { difference in
                var next = store.folders
                difference.apply(to: &next)
                // Also for a drop back into its own place: the row glides there.
                DropLanding.target = rowFrames.landing(of: difference.sources.first, in: next.map(\.id),
                                                       oldOrder: store.folders.map(\.id))
                guard next.map(\.id) != store.folders.map(\.id) else { return }
                store.reorderFolders(to: next)
            }
            .onDropSessionUpdated { session in
                switch session.phase {
                case .entering: DropLanding.prepare(); rowFrames.dragEntered()
                case .ended, .dataTransferCompleted: DropLanding.target = nil
                default: break
                }
            }
        }
        // A scroll during a drag moves every place a row can land in (book 7.18).
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, y in
            rowFrames.scrollOffset = y
        }
        .frame(minWidth: 200)
        .onChange(of: isRenameFieldFocused) { _, focused in
            if !focused, let id = editingFolderID { commitRename(id) }
        }
        .alert("Delete folder?", isPresented: $showDeleteAlert, presenting: folderToDelete) { folder in
            Button("Delete", role: .destructive) {
                store.deleteFolder(folder)
                if selectedFolder?.id == folder.id {
                    selectedFolder = store.folders.first
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { folder in
            Text("Are you sure you want to delete \"\(folder.name)\"?")
        }
    }

    @ViewBuilder
    private func folderRow(_ folder: MenuBarFolder) -> some View {
        // The selected row sits on a grey fill (Goran, 2026-12-20), light enough that
        // the row keeps its own colours: the name .primary, the rest .secondary.
        let isSelected = selectedFolder?.id == folder.id

        HStack(spacing: Self.itemGap) {
            // Brandbook 7.18: the grip is .secondary at all times.
            DragGrip()
                .help("Drag to reorder")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)   // Move Up and Move Down are its VoiceOver path

            // The folder's own menu bar glyph, so a pasted custom SVG shows here
            // too. Template rendering lets it take the row's foreground, and the
            // grip's height keeps both row glyphs on one line.
            Group {
                if let img = folderStatusIcon(folder, size: DragGrip.height) {
                    Image(nsImage: img)
                        .renderingMode(.template)
                } else {
                    Image(systemName: "folder")
                }
            }
            .frame(width: DragGrip.height, height: DragGrip.height)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)

            if editingFolderID == folder.id {
                ZStack(alignment: .leading) {
                    // Keeps the row's height: the click that ends the edit would otherwise
                    // move the rows below it, and miss the button it was on.
                    nameAndCount(folder).hidden()
                    TextField("Folder name", text: $editedName)
                        .onSubmit { commitRename(folder.id) }
                        .textFieldStyle(.bordered)
                        .textInputBorderShape(.roundedRectangle)
                        .focused($isRenameFieldFocused)
                        // Focused once the field is in the window (brandbook 19).
                        .onAppear { isRenameFieldFocused = true }
                        // Escape keeps the old name (brandbook 19).
                        .onExitCommand { editingFolderID = nil }
                        .clickAwayEndsEditing()
                }
            } else {
                nameAndCount(folder)
                    .contentShape(Rectangle())
                    .simultaneousGesture(TapGesture(count: 2).onEnded { startRename(folder) })
                    // The tap that selects the row is on all of it, which VoiceOver cannot press.
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                    .accessibilityAction { selectedFolder = folder }
            }

            Spacer()

            if editingFolderID != folder.id {
                // Brandbook 7.5: the tools are always shown, in the text colour, and
                // nothing in the row changes under the pointer.
                HStack(spacing: Self.itemGap) {
                    Button(action: { store.toggleHidden(for: folder) }) {
                        Image(systemName: folder.isHidden ? "eye.slash" : "eye")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(PressedButtonStyle())
                    .help(folder.isHidden ? "Show in the menu bar" : "Hide from the menu bar")
                    // The eye's own name is "Show", which is the opposite of what it does here.
                    .accessibilityLabel("\(folder.isHidden ? "Show" : "Hide") \(folder.name)")

                    Button(action: {
                        folderToDelete = folder
                        showDeleteAlert = true
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(PressedButtonStyle())
                    .help("Delete")
                    .accessibilityLabel("Delete \(folder.name)")
                }
            }
        }
        // Inner padding, inside the fill. Reaches the 20pt margin the rows below
        // the list use, so the grip lines up with their labels.
        .padding(.leading, Self.contentMargin - Self.gap)
        .padding(.trailing, Self.contentMargin - Self.gap)
        .padding(.vertical, Self.contentPaddingY)
        .frame(maxWidth: .infinity, alignment: .leading)
        // The fill rides on the content. 6pt is the radius brand book 13
        // specifies for rows.
        .background { RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? AppColors.tileFill : Color.clear) }
        // Outer padding: the visible whitespace around the fill.
        .padding(.horizontal, Self.gap)
        .padding(.vertical, Self.gap / 2)
        // Hit testing goes last, so the whole padded row selects, not just the
        // area the labels happen to cover.
        .contentShape(Rectangle())
        .onTapGesture { selectedFolder = folder }
        .contextMenu {
            Button(folder.isHidden ? "Show in Menu Bar" : "Hide from Menu Bar") {
                store.toggleHidden(for: folder)
            }
            Button("Rename") {
                // A right-click leaves another app in front, and what is typed would go there.
                AppDelegate.shared?.showSettingsWindow()
                startRename(folder)
            }
            Divider()
            Button("Delete Folder", role: .destructive) {
                folderToDelete = folder
                showDeleteAlert = true
            }
        }
    }

    private func nameAndCount(_ folder: MenuBarFolder) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            // Brandbook 7.5: names in a row are 13pt.
            Text(folder.name)
                .font(.system(size: 13))
                .lineLimit(1)
                .foregroundStyle(.primary)

            // Brandbook 3.2: status and metadata are 11pt regular, under the name.
            Text(appCountText(folder.apps.count))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }

    private func startRename(_ folder: MenuBarFolder) {
        // As it is now: the menu holds the folder from when it opened, and a name half typed in
        // the header is saved while it is open.
        editedName = store.folders.first { $0.id == folder.id }?.name ?? folder.name
        editingFolderID = folder.id
    }

    /// The store keeps the old name when nothing is typed.
    private func commitRename(_ id: UUID) {
        editingFolderID = nil
        guard let folder = store.folders.first(where: { $0.id == id }), editedName != folder.name else { return }
        store.renameFolder(folder, to: editedName)
    }

    /// Keyboard and VoiceOver path: a row that only a pointer can move is a control
    /// half finished.
    private func move(_ folder: MenuBarFolder, by step: Int) {
        guard let next = store.folders.moving(folder.id, by: step) else { return }
        withAnimation(Self.settle) { store.reorderFolders(to: next) }
    }
}
