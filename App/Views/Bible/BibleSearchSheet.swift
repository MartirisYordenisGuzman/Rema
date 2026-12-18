import SwiftUI

struct BibleSearchSheet: View {
    @Environment(\.dismiss) private var dismiss
    let versionId: String
    let onSelectResult: (BibleSearchResult) -> Void

    @State private var query = ""
    @State private var results: [BibleSearchResult] = []
    @State private var isSearching = false
    @State private var hasSearched = false

    private let quickSuggestions = ["pastor", "paz", "fortalece", "amor", "no temas", "sabiduría"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !hasSearched && query.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Búsquedas sugeridas")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                            .padding(.top, 14)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickSuggestions, id: \.self) { term in
                                    Button {
                                        query = term
                                        Task { await runSearch() }
                                    } label: {
                                        Text(term)
                                            .font(.subheadline)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(RemaBrand.platformSecondaryBackground)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                        Spacer()
                    }
                } else if isSearching {
                    Spacer()
                    ProgressView("Buscando en \(BibleVersion.find(versionId).shortName)…")
                    Spacer()
                } else if results.isEmpty {
                    ContentUnavailableView(
                        "Sin resultados",
                        systemImage: "magnifyingglass",
                        description: Text("No encontramos versículos con “\(query)”. Prueba otra palabra clave.")
                    )
                } else {
                    List(results) { item in
                        Button {
                            onSelectResult(item)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Text(item.reference)
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(RemaBrand.accent)
                                    Spacer()
                                    Text(BibleVersion.find(item.versionId).shortName)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                                Text(item.text)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                    .lineLimit(3)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .searchable(text: $query, prompt: "Buscar palabra o frase…")
            .onSubmit(of: .search) {
                Task { await runSearch() }
            }
            .navigationTitle("Buscar en la Biblia")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Buscar") {
                        Task { await runSearch() }
                    }
                    .disabled(query.trimmingCharacters(in: .whitespaces).count < 2)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 520)
        #endif
    }

    private func runSearch() async {
        isSearching = true
        hasSearched = true
        results = await BibleService.shared.search(query: query, versionId: versionId)
        isSearching = false
    }
}
