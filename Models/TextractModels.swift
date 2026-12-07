import Foundation

// MARK: - Request

struct AnalyzeIDRequest: Encodable {
    /// Base64-encoded JPEG/PNG, delantera
    let frontImage: String
    /// Base64-encoded JPEG/PNG, trasera
    let backImage: String
}

// MARK: - Response

struct AnalyzeIDResponse: Decodable {
    let success: Bool
    let fields: [IDField]?
    let errorMessage: String?
}

struct IDField: Decodable, Identifiable {
    var id: String { type }
    let type: String
    let value: String
    let confidence: Double
}

// MARK: - Computed helpers

extension AnalyzeIDResponse {
    /// Devuelve el valor de un campo por su tipo, o nil si no existe.
    func value(for fieldType: String) -> String? {
        fields?.first { $0.type == fieldType }?.value
    }
}
