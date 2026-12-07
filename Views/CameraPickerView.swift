import SwiftUI
import UIKit

/// Wrapper de UIImagePickerController para usar dentro de SwiftUI.
/// Permite elegir entre cámara y biblioteca de fotos.
struct CameraPickerView: UIViewControllerRepresentable {

    @Binding var image: UIImage?
    var sourceType: UIImagePickerController.SourceType = .camera
    var onDismiss: () -> Void = {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        // Usa cámara si está disponible; en simulador cae a la fototeca.
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera)
            ? sourceType
            : .photoLibrary
        picker.delegate   = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    // -------------------------------------------------------------------------
    // MARK: Coordinator
    // -------------------------------------------------------------------------

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraPickerView

        init(_ parent: CameraPickerView) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let uiImage = info[.originalImage] as? UIImage {
                parent.image = uiImage
            }
            picker.dismiss(animated: true) {
                self.parent.onDismiss()
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true) {
                self.parent.onDismiss()
            }
        }
    }
}
