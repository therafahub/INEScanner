import SwiftUI

/// Tarjeta que muestra la miniatura de la foto capturada (o un placeholder)
/// y un botón para capturar o recapturar.
struct ImageCaptureCard: View {
    let title: String
    let systemImage: String
    let image: UIImage?
    let onTap: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.headline)

            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
                    .aspectRatio(1.586, contentMode: .fit) // proporción tarjeta ID

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: systemImage)
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("Toca para capturar")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .onTapGesture(perform: onTap)

            Button(action: onTap) {
                Label(
                    image == nil ? "Capturar" : "Recapturar",
                    systemImage: image == nil ? "camera" : "arrow.triangle.2.circlepath.camera"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }
}
