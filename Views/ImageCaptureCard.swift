import SwiftUI

/// Modo de captura de la tarjeta.
enum CaptureMode {
    /// Abre la cámara o fototeca para capturar una imagen (ej. INE).
    case photo
    /// Abre el selector de archivos para elegir un PDF o imagen (ej. estado de cuenta).
    case document
}

/// Tarjeta reutilizable que muestra el archivo seleccionado (o un placeholder)
/// y un botón para capturar o seleccionar.
struct ImageCaptureCard: View {
    let title: String
    let systemImage: String
    let mode: CaptureMode

    // Para modo .photo
    var image: UIImage?

    // Para modo .document
    var fileName: String?

    let onTap: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.headline)

            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
                    .aspectRatio(mode == .photo ? 1.586 : 1.8, contentMode: .fit)

                switch mode {
                case .photo:
                    photoContent
                case .document:
                    documentContent
                }
            }
            .onTapGesture(perform: onTap)

            Button(action: onTap) {
                Label(buttonLabel, systemImage: buttonIcon)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    // -------------------------------------------------------------------------
    // MARK: Subvistas
    // -------------------------------------------------------------------------

    @ViewBuilder
    private var photoContent: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            placeholder(icon: systemImage, text: "Toca para capturar")
        }
    }

    @ViewBuilder
    private var documentContent: some View {
        if let fileName {
            VStack(spacing: 8) {
                Image(systemName: "doc.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.blue)
                Text(fileName)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
        } else {
            placeholder(icon: systemImage, text: "Toca para seleccionar")
        }
    }

    private func placeholder(icon: String, text: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // -------------------------------------------------------------------------
    // MARK: Helpers
    // -------------------------------------------------------------------------

    private var hasContent: Bool {
        mode == .photo ? image != nil : fileName != nil
    }

    private var buttonLabel: String {
        hasContent ? "Cambiar" : (mode == .photo ? "Capturar" : "Seleccionar archivo")
    }

    private var buttonIcon: String {
        if hasContent {
            return mode == .photo ? "arrow.triangle.2.circlepath.camera" : "arrow.triangle.2.circlepath"
        }
        return mode == .photo ? "camera" : "doc.badge.plus"
    }
}
