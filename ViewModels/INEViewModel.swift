import SwiftUI
import Combine

@MainActor
final class INEViewModel: ObservableObject {

    // -------------------------------------------------------------------------
    // MARK: Published state
    // -------------------------------------------------------------------------

    @Published var frontImage: UIImage?
    @Published var backImage: UIImage?

    @Published var result: AnalyzeIDResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Para presentar el picker
    @Published var showingPicker   = false
    @Published var currentSide: Side = .front

    enum Side { case front, back }

    // -------------------------------------------------------------------------
    // MARK: Dependencies
    // -------------------------------------------------------------------------

    private let apiService: INEAPIService

    init(apiService: INEAPIService? = nil) {
        self.apiService = apiService ?? INEAPIService()
    }


    // -------------------------------------------------------------------------
    // MARK: Intents
    // -------------------------------------------------------------------------

    func selectImage(for side: Side) {
        currentSide = side
        showingPicker = true
    }

    func imageSelected(_ image: UIImage) {
        switch currentSide {
        case .front: frontImage = image
        case .back:  backImage  = image
        }
        // Limpia resultados anteriores al capturar una nueva foto
        result = nil
        errorMessage = nil
    }

    func submit() async {
        guard let front = frontImage, let back = backImage else {
            errorMessage = "Captura ambas caras de la INE antes de enviar."
            return
        }

        isLoading    = true
        errorMessage = nil
        result       = nil

        defer { isLoading = false }

        do {
            result = try await apiService.analyzeID(front: front, back: back)
            if result?.success == false {
                errorMessage = result?.errorMessage ?? "El servidor reportó un error desconocido."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reset() {
        frontImage   = nil
        backImage    = nil
        result       = nil
        errorMessage = nil
    }
}
