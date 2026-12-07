import UIKit

enum INEAPIError: LocalizedError {
    case missingImages
    case encodingFailed
    case httpError(Int)
    case decodingFailed(Error)
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .missingImages:
            return "Captura ambas caras de la INE antes de enviar."
        case .encodingFailed:
            return "No se pudieron codificar las imágenes."
        case .httpError(let code):
            return "El servidor respondió con error \(code)."
        case .decodingFailed(let error):
            return "No se pudo interpretar la respuesta: \(error.localizedDescription)"
        case .networkError(let error):
            return "Error de red: \(error.localizedDescription)"
        }
    }
}

final class INEAPIService {

    // -------------------------------------------------------------------------
    // MARK: Configuration
    // -------------------------------------------------------------------------

    static let apiURL = APIConfig.analyzeIDURL

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // -------------------------------------------------------------------------
    // MARK: Public interface
    // -------------------------------------------------------------------------

    /// Redimensiona una imagen si supera el ancho máximo indicado.
        private func resize(_ image: UIImage, maxWidth: CGFloat) -> UIImage {
            guard image.size.width > maxWidth else { return image }
            let scale   = maxWidth / image.size.width
            let newSize = CGSize(width: maxWidth, height: image.size.height * scale)
            let renderer = UIGraphicsImageRenderer(size: newSize)
            return renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
        }
    
    /// Envía las imágenes delantera y trasera al backend y devuelve el resultado de Textract.
        func analyzeID(front: UIImage, back: UIImage) async throws -> AnalyzeIDResponse {
            let frontResized = resize(front, maxWidth: 1280)
            let backResized  = resize(back,  maxWidth: 1280)

            guard
                let frontData = frontResized.jpegData(compressionQuality: 0.60),
                let backData  = backResized.jpegData(compressionQuality: 0.60)
            else {
                throw INEAPIError.encodingFailed
            }

        let body = AnalyzeIDRequest(
            frontImage: frontData.base64EncodedString(),
            backImage:  backData.base64EncodedString()
        )

        var request = URLRequest(url: Self.apiURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            request.httpBody = try JSONEncoder().encode(body)
        } catch {
            throw INEAPIError.encodingFailed
        }

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw INEAPIError.networkError(error)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw INEAPIError.httpError(http.statusCode)
        }

        do {
            return try JSONDecoder().decode(AnalyzeIDResponse.self, from: data)
        } catch {
            throw INEAPIError.decodingFailed(error)
        }
    }
}
