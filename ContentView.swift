import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = INEViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // ----------------------------------------------------------
                    // Tarjetas de captura
                    // ----------------------------------------------------------
                    ImageCaptureCard(
                        title: "Frente",
                        systemImage: "person.crop.rectangle",
                        image: viewModel.frontImage
                    ) {
                        viewModel.selectImage(for: .front)
                    }

                    ImageCaptureCard(
                        title: "Reverso",
                        systemImage: "rectangle.and.text.magnifyingglass",
                        image: viewModel.backImage
                    ) {
                        viewModel.selectImage(for: .back)
                    }

                    // ----------------------------------------------------------
                    // Botón de envío
                    // ----------------------------------------------------------
                    Button {
                        Task { await viewModel.submit() }
                    } label: {
                        Group {
                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Label("Analizar con Textract", systemImage: "sparkle.magnifyingglass")
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.frontImage == nil || viewModel.backImage == nil || viewModel.isLoading)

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
            .navigationTitle("Escáner INE")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if viewModel.frontImage != nil || viewModel.backImage != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Reiniciar") { viewModel.reset() }
                    }
                }
            }
        }
        // ------------------------------------------------------------------
        // Sheet del picker de cámara/galería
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
    }
}

#Preview {
    ContentView()
}
