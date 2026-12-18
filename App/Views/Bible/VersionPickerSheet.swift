import SwiftUI

struct VersionPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var bibleService = BibleService.shared
    @Binding var selectedVersionId: String

    @State private var searchText = ""
    @State private var languageFilter = "all" // "all", "es", "en"

    private var filteredVersions: [BibleVersion] {
        bibleService.availableVersions.filter { v in
            let matchesLang = (languageFilter == "all" || v.languageCode == languageFilter)
            let matchesQuery = searchText.isEmpty
                || v.shortName.localizedCaseInsensitiveContains(searchText)
                || v.fullName.localizedCaseInsensitiveContains(searchText)
            return matchesLang && matchesQuery
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Idioma", selection: $languageFilter) {
                    Text("Todos").tag("all")
                    Text("Español").tag("es")
                    Text("English").tag("en")
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 10)

                List(filteredVersions) { version in
                    Button {
                        selectedVersionId = version.id
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Text(version.shortName)
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    version.id.caseInsensitiveCompare(selectedVersionId) == .orderedSame
                                        ? RemaBrand.accent
                                        : RemaBrand.platformTertiaryBackground
                                )
                                .foregroundStyle(
                                    version.id.caseInsensitiveCompare(selectedVersionId) == .orderedSame
                                        ? .white
                                        : .primary
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(version.fullName)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    if version.isBundledOffline {
                                        Label("Offline", systemImage: "arrow.down.circle.fill")
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(Color(hex: "#4E8B6E"))
                                    }
                                }
                                if !version.description.isEmpty {
                                    Text(version.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if version.id.caseInsensitiveCompare(selectedVersionId) == .orderedSame {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(RemaBrand.accent)
                                    .fontWeight(.bold)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .searchable(text: $searchText, prompt: "Buscar versión (RVR1960, NVI, NTV…)")
            .navigationTitle("Versiones de la Biblia")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await bibleService.refreshAvailableVersions() }
                    } label: {
                        if bibleService.isRefreshingCatalog {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .help("Actualizar catálogo de versiones en línea")
                }
            }
            .task {
                await bibleService.refreshAvailableVersions()
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 500)
        #endif
    }
}
