import SwiftUI
import UniformTypeIdentifiers
import VittoraCore

struct DocumentImportView: View {
    @Environment(\.dismiss) private var dismiss
    let onDocumentSelected: (Data, String) -> Void

    #if os(iOS) || os(visionOS)
    @State private var showFilePicker = false
    #endif
    @State private var importError: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: VSpacing.xl) {
                Image(systemName: "folder.badge.plus")
                    .font(.system(size: 56))
                    .foregroundStyle(VColors.primaryOnSurface)

                Text(String(localized: "Import Document"))
                    .font(VTypography.title3)
                    .foregroundColor(VColors.textPrimary)

                Text(String(localized: "Supported: JPEG, PNG, PDF"))
                    .font(VTypography.caption1)
                    .foregroundColor(VColors.textSecondary)

                #if os(iOS) || os(visionOS)
                Button(String(localized: "Choose File")) {
                    showFilePicker = true
                }
                .buttonStyle(.borderedProminent)
                .tint(VColors.primary)
                .fileImporter(
                    isPresented: $showFilePicker,
                    allowedContentTypes: [.jpeg, .png, .pdf],
                    allowsMultipleSelection: false
                ) { result in
                    handleFileImport(result)
                }
                #else
                Button(String(localized: "Choose File")) {
                    openMacFilePicker()
                }
                .buttonStyle(.borderedProminent)
                .tint(VColors.primary)
                #endif
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(VColors.background)
            .navigationTitle(String(localized: "Import"))
            #if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                        .font(.body)
                        .foregroundStyle(VColors.textPrimary)
                        .vDialogCancelButton()
                }
                .vDialogToolbarItem()
            }
            .errorAlert(message: $importError)
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            importError = error.localizedDescription
            return
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                onDocumentSelected(data, mimeType(for: url))
                dismiss()
            } catch {
                importError = error.localizedDescription
            }
        }
    }

    #if os(macOS)
    private func openMacFilePicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.jpeg, .png, .pdf]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            onDocumentSelected(data, mimeType(for: url))
            dismiss()
        } catch {
            importError = error.localizedDescription
        }
    }
    #endif

    private func mimeType(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "pdf": return "application/pdf"
        default: return "application/octet-stream"
        }
    }
}

#Preview {
    DocumentImportView(onDocumentSelected: { _, _ in })
}
