import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Wrapper de UIDocumentPickerViewController para seleccionar PDFs o imágenes
/// desde Files, iCloud Drive, etc.
struct DocumentPickerView: UIViewControllerRepresentable {

    /// PDF seleccionado como Data
    @Binding var fileData: Data?
    /// Nombre del archivo seleccionado
    @Binding var fileName: String?

    var onDismiss: () -> Void = {}

    // Tipos permitidos: PDF e imágenes
    private let allowedTypes: [UTType] = [.pdf, .image, .jpeg, .png]

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: allowedTypes)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        picker.shouldShowFileExtensions = true
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    // -------------------------------------------------------------------------
    // MARK: Coordinator
    // -------------------------------------------------------------------------

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPickerView

        init(_ parent: DocumentPickerView) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else {
                parent.onDismiss()
                return
            }

            // Solicita acceso al archivo en su ubicación segura
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }

            do {
                parent.fileData = try Data(contentsOf: url)
                parent.fileName = url.lastPathComponent
            } catch {
                parent.fileData = nil
                parent.fileName = nil
            }

            parent.onDismiss()
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.onDismiss()
        }
    }
}
