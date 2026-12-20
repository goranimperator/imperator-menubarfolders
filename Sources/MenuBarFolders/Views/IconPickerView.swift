import SwiftUI

struct IconPickerView: View {
    @Binding var selectedIconName: String
    var onPasteSVG: ((String) -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var showPasteSVG = false
    @State private var svgText = ""
    @State private var svgPreview: NSImage?
    @State private var svgError = false

    private let columns = Array(repeating: GridItem(.fixed(44), spacing: 6), count: 8)

    private var filteredIcons: [String] {
        if searchText.isEmpty { return FolderIcons.symbols }
        // A symbol is found by its own name or by the name it had before the move.
        return FolderIcons.symbols.filter { symbol in
            FolderIcons.searchTerms(for: symbol).contains { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if showPasteSVG {
                pasteSVGView
            } else {
                searchBar
                Divider()
                iconGrid
            }
        }
        .frame(width: 420, height: 480)
        // Escape closes the sheet, as Cancel would (brandbook 7.17): the choice is
        // already saved, so there is nothing to undo.
        .onExitCommand { dismiss() }
    }

    @ViewBuilder
    private var header: some View {
        HStack {
            Text("Choose Icon")
                .font(.headline)
            Spacer()
            if onPasteSVG != nil {
                // Brandbook 7.17: a sheet's other actions are .bordered.
                Button(showPasteSVG ? "Choose Icon" : "Paste SVG") {
                    showPasteSVG.toggle(); svgText = ""; svgPreview = nil; svgError = false
                }
                .buttonStyle(.bordered)
            }
            // The sheet's default action, Return, while no pasted icon is waiting to
            // be used; Escape closes it too.
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.brand)
                .keyboardShortcut(svgPreview == nil ? .defaultAction : nil)
        }
        .padding()
    }

    @ViewBuilder
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search icons", text: $searchText)
                .textFieldStyle(.plain)
        }
        .padding(8)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var iconGrid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(filteredIcons, id: \.self) { name in
                    iconCell(name: name)
                }
            }
            .padding(12)
        }
    }

    @ViewBuilder
    private var pasteSVGView: some View {
        VStack(spacing: 16) {
            Text("Paste the markup of an SVG icon")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $svgText)
                    .font(.system(size: 11, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .foregroundColor(.white)
                    .padding(8)

                if svgText.isEmpty {
                    Text("<svg>...paste here...</svg>")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.3))
                        .padding(12)
                        .allowsHitTesting(false)
                }
            }
            .background(Color(NSColor.textBackgroundColor).opacity(0.12))
            // Brandbook 13: a text input's corner is 8pt.
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.white.opacity(0.3), lineWidth: 1)
            )
            .cornerRadius(8)
            .frame(maxHeight: .infinity)
            .onChange(of: svgText) { _, newValue in
                validateSVG(newValue)
            }

            if let preview = svgPreview {
                HStack(spacing: 12) {
                    Image(nsImage: preview)
                        .frame(width: 40, height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.white.opacity(0.08))
                        )
                    Text("Preview")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    // The default action while a pasted icon is waiting (7.17).
                    Button("Use This Icon") {
                        onPasteSVG?(svgText.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppColors.brand)
                    .keyboardShortcut(.defaultAction)
                }
            } else if svgError && !svgText.isEmpty {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(AppColors.error)
                    Text("Could not parse SVG")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }
        }
        .padding()
    }

    private func validateSVG(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.contains("<svg"), trimmed.contains("</svg>") || trimmed.contains("/>") else {
            svgPreview = nil
            svgError = !trimmed.isEmpty
            return
        }
        if let img = FolderIcons.makePreviewImage(trimmed, size: 40, color: .white) {
            svgPreview = img
            svgError = false
        } else {
            svgPreview = nil
            svgError = true
        }
    }

    @ViewBuilder
    private func iconCell(name: String) -> some View {
        let isSelected = selectedIconName == name
        Button(action: {
            selectedIconName = name
        }) {
            if let img = FolderIcons.previewImage(named: name, size: 20) {
                Image(nsImage: img)
                    .frame(width: 40, height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isSelected
                                ? AppColors.brand.opacity(0.15)
                                : Color.primary.opacity(0.03))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(isSelected
                                ? AppColors.brand
                                : Color.clear, lineWidth: 2)
                    )
            }
        }
        .buttonStyle(.borderless)
        .help(name)
    }
}
