import SwiftUI

/// Modo de operación de la app.
enum ScanMode: String, CaseIterable {
    case ine       = "INE"
    case statement = "Estado de cuenta"

    var icon: String {
        switch self {
        case .ine:       return "person.crop.rectangle"
        case .statement: return "doc.text.magnifyingglass"
        }
    }
}

struct ContentView: View {
    @StateObject private var viewModel = INEViewModel()

    @State private var scanMode: ScanMode = .ine
    @State private var showingDocumentPicker = false

    // Estado de cuenta
    @State private var statementData: Data?
    @State private var statementFileName: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // ----------------------------------------------------------
                    // Selector de modo
                    // ----------------------------------------------------------
                    Picker("Modo", selection: $scanMode) {
                        ForEach(ScanMode.allCases, id: \.self) { mode in
                            Label(mode.rawValue, systemImage: mode.icon).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: scanMode) { _ in
                        viewModel.reset()
                        statementData = nil
                        statementFileName = nil
                    }

                    // ----------------------------------------------------------
                    // Contenido según modo
                    // ----------------------------------------------------------
                    switch scanMode {
                    case .ine:
                        ineCapture
                    case .statement:
                        statementCapture
                    }

                    // ----------------------------------------------------------
                    // Botón de envío
                    // ----------------------------------------------------------
                    Button {
                        Task { await viewModel.submit() }
                    } label: {
                        Group {
                            if viewModel.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Label(submitLabel, systemImage: "sparkle.magnifyingglass")
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canSubmit || viewModel.isLoading)

                    // ----------------------------------------------------------
                    // Error
                    // ----------------------------------------------------------
                    if let error = viewModel.errorMessage {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text(error)
                                .font(.callout)
                                .foregroundStyle(.red)
                        }
                        .padding()
                        .background(Color.red.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    // ----------------------------------------------------------
                    // Resultados
                    // ----------------------------------------------------------
                    if let result = viewModel.result {
                        ResultsView(response: result) {
                            viewModel.reset()
                        }
                    }
                }
                .padding()
            }
            .navigationTitle(scanMode == .ine ? "Escáner INE" : "Estado de cuenta")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if hasAnyContent {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Reiniciar") {
                            viewModel.reset()
                            statementData = nil
                            statementFileName = nil
                        }
                    }
                }
            }
        }
        // ------------------------------------------------------------------
        // Sheet — cámara/fototeca para INE
        // ------------------------------------------------------------------
        .sheet(isPresented: $viewModel.showingPicker) {
            CameraPickerView(
                image: Binding(
                    get: {
                        viewModel.currentSide == .front
                            ? viewModel.frontImage
                            : viewModel.backImage
                    },
                    set: { newImage in
                        if let img = newImage { viewModel.imageSelected(img) }
                    }
                ),
                sourceType: .camera
            ) {
                viewModel.showingPicker = false
            }
            .ignoresSafeArea()
        }
        // ------------------------------------------------------------------
        // Sheet — selector de archivos para estado de cuenta
        // ------------------------------------------------------------------
        .sheet(isPresented: $showingDocumentPicker) {
            DocumentPickerView(
                fileData: $statementData,
                fileName: $statementFileName
            ) {
                showingDocumentPicker = false
            }
        }
    }

    // -------------------------------------------------------------------------
    // MARK: Subvistas
    // -------------------------------------------------------------------------

    @ViewBuilder
    private var ineCapture: some View {
        ImageCaptureCard(
            title: "Frente",
            systemImage: "person.crop.rectangle",
            mode: .photo,
            image: viewModel.frontImage
        ) {
            viewModel.selectImage(for: .front)
        }

        ImageCaptureCard(
            title: "Reverso",
            systemImage: "rectangle.and.text.magnifyingglass",
            mode: .photo,
            image: viewModel.backImage
        ) {
            viewModel.selectImage(for: .back)
        }
    }

    @ViewBuilder
    private var statementCapture: some View {
        ImageCaptureCard(
            title: "Estado de cuenta",
            systemImage: "doc.text",
            mode: .document,
            fileName: statementFileName
        ) {
            showingDocumentPicker = true
        }

        if statementFileName != nil {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Archivo listo para procesar")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // -------------------------------------------------------------------------
    // MARK: Helpers
    // -------------------------------------------------------------------------

    private var canSubmit: Bool {
        switch scanMode {
        case .ine:       return viewModel.frontImage != nil && viewModel.backImage != nil
        case .statement: return statementData != nil
        }
    }

    private var hasAnyContent: Bool {
        viewModel.frontImage != nil || viewModel.backImage != nil || statementData != nil
    }

    private var submitLabel: String {
        scanMode == .ine ? "Analizar con Textract" : "Procesar estado de cuenta"
    }
}

#Preview {
    ContentView()
}
