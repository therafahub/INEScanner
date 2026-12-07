import SwiftUI

/// Muestra los campos extraídos por Textract en una lista legible.
struct ResultsView: View {
    let response: AnalyzeIDResponse
    let onReset: () -> Void

    // Campos relevantes de una INE y sus etiquetas en español
    private let fieldLabels: [(key: String, label: String)] = [
        ("LAST_NAME",         "Apellidos"),
        ("FIRST_NAME",        "Nombre(s)"),
        ("DATE_OF_BIRTH",     "Fecha de nacimiento"),
        ("DATE_OF_EXPIRY",    "Vigencia"),
        ("DOCUMENT_NUMBER",   "Número de documento"),
        ("ID_TYPE",           "Tipo de ID"),
        ("ADDRESS",           "Domicilio"),
        ("STATE_NAME",        "Estado"),
        ("COUNTY",            "Municipio"),
        ("PLACE_OF_BIRTH",    "Lugar de nacimiento"),
        ("SEX",               "Sexo"),
        ("RESTRICTION",       "Restricciones"),
        ("VETERAN",           "Veterano"),
        ("CLASS",             "Clase"),
        ("ENDORSEMENTS",      "Endosos"),
        ("MRZ_CODE",          "MRZ"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Label("Resultado", systemImage: "checkmark.seal.fill")
                    .font(.title2.bold())
                    .foregroundStyle(.green)
                Spacer()
                Button("Nueva captura", action: onReset)
                    .buttonStyle(.bordered)
            }
            .padding(.bottom, 16)

            if let fields = response.fields, !fields.isEmpty {
                ForEach(orderedFields(from: fields)) { field in
                    FieldRow(label: label(for: field.type), value: field.value, confidence: field.confidence)
                    Divider()
                }
            } else {
                ContentUnavailableView(
                    "Sin campos detectados",
                    systemImage: "magnifyingglass",
                    description: Text("Textract no pudo extraer información. Intenta con una foto más nítida.")
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
    }

    // -------------------------------------------------------------------------
    // MARK: Helpers
    // -------------------------------------------------------------------------

    /// Ordena los campos según fieldLabels; los desconocidos van al final.
    private func orderedFields(from fields: [IDField]) -> [IDField] {
        let order = fieldLabels.map(\.key)
        return fields.sorted {
            let i0 = order.firstIndex(of: $0.type) ?? Int.max
            let i1 = order.firstIndex(of: $1.type) ?? Int.max
            return i0 < i1
        }
    }

    private func label(for type: String) -> String {
        fieldLabels.first { $0.key == type }?.label ?? type
    }
}

// -------------------------------------------------------------------------
// MARK: - FieldRow
// -------------------------------------------------------------------------

private struct FieldRow: View {
    let label: String
    let value: String
    let confidence: Double

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.body)
            }
            Spacer()
            Text("\(Int(confidence))%")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(confidenceColor)
                .padding(.top, 2)
        }
        .padding(.vertical, 8)
    }

    private var confidenceColor: Color {
        switch confidence {
        case 90...: return .green
        case 70..<90: return .orange
        default: return .red
        }
    }
}
