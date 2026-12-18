import SwiftUI
import SwiftData

struct MemorizeLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState

    @Query(sort: \MemorizedVerse.createdAt, order: .reverse) private var verses: [MemorizedVerse]
    @Query(sort: \VerseTag.sortOrder) private var tags: [VerseTag]

    @State private var selectedTagID: UUID? = nil
    @State private var searchText = ""
    @State private var masteryFilter: MasteryFilter = .all
    @State private var practicingVerse: MemorizedVerse?
    @State private var editingVerseTags: MemorizedVerse?
    @State private var showTagManager = false
    @State private var showManualAddSheet = false

    enum MasteryFilter: String, CaseIterable, Identifiable {
        case all = "Todos"
        case learning = "Aprendiendo"
        case mastered = "Dominados"
        var id: String { rawValue }
    }

    private var filteredVerses: [MemorizedVerse] {
        verses.filter { v in
            let matchesTag = selectedTagID == nil || v.tagIDs.contains(selectedTagID!)
            let matchesMastery: Bool = {
                switch masteryFilter {
                case .all: return true
                case .learning: return v.masteryLevel < 90
                case .mastered: return v.masteryLevel >= 90
                }
            }()
            let matchesQuery = searchText.isEmpty
                || v.reference.localizedCaseInsensitiveContains(searchText)
                || v.text.localizedCaseInsensitiveContains(searchText)
            return matchesTag && matchesMastery && matchesQuery
        }
    }

    private var tagMap: [UUID: VerseTag] {
        Dictionary(uniqueKeysWithValues: tags.map { ($0.id, $0) })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                tagFilterBar
                masterySegmentedRow

                if filteredVerses.isEmpty {
                    emptyStateView
                } else {
                    LazyVStack(spacing: 14) {
                        ForEach(filteredVerses) { verse in
                            verseCard(verse)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: 880)
            .frame(maxWidth: .infinity)
        }
        .background(RemaBrand.platformGroupedBackground.ignoresSafeArea())
        .navigationTitle("Memorizar")
        .searchable(text: $searchText, prompt: "Buscar versículo o referencia…")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    showTagManager = true
                } label: {
                    Label("Etiquetas", systemImage: "tag")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        appState.selectedTab = .bible
                    } label: {
                        Label("Elegir desde la Biblia", systemImage: "book.fill")
                    }
                    Button {
                        showManualAddSheet = true
                    } label: {
                        Label("Añadir manualmente", systemImage: "square.and.pencil")
                    }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(RemaBrand.accent)
                }
            }
        }
        .onAppear {
            if let incomingTag = appState.filterTagIDInLibrary {
                selectedTagID = incomingTag
                appState.filterTagIDInLibrary = nil
            }
            if let targetID = appState.practiceTargetVerseID,
               let match = verses.first(where: { $0.id == targetID }) {
                practicingVerse = match
                appState.practiceTargetVerseID = nil
            }
        }
        .onChange(of: appState.filterTagIDInLibrary) { _, newValue in
            if let newValue {
                selectedTagID = newValue
                appState.filterTagIDInLibrary = nil
            }
        }
        .onChange(of: appState.practiceTargetVerseID) { _, newID in
            if let newID, let match = verses.first(where: { $0.id == newID }) {
                practicingVerse = match
                appState.practiceTargetVerseID = nil
            }
        }
        .sheet(item: $practicingVerse) { verse in
            PracticeSessionView(verse: verse)
        }
        .sheet(item: $editingVerseTags) { verse in
            EditMemorizedVerseSheet(verse: verse)
        }
        .sheet(isPresented: $showTagManager) {
            TagManagerSheet()
        }
        .sheet(isPresented: $showManualAddSheet) {
            ManualAddVerseSheet()
        }
    }

    // MARK: - Tag Filter Strip

    private var tagFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                tagChip(
                    title: "Todos",
                    icon: "square.grid.2x2",
                    color: RemaBrand.accent,
                    isSelected: selectedTagID == nil
                ) {
                    selectedTagID = nil
                }

                ForEach(tags) { tag in
                    tagChip(
                        title: tag.name,
                        icon: tag.icon,
                        color: Color(hex: tag.colorHex),
                        isSelected: selectedTagID == tag.id
                    ) {
                        selectedTagID = (selectedTagID == tag.id) ? nil : tag.id
                    }
                }

                Button {
                    showTagManager = true
                } label: {
                    Label("Gestionar", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RemaBrand.platformSecondaryBackground)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func tagChip(
        title: String,
        icon: String,
        color: Color,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(isSelected ? color : RemaBrand.platformSecondaryBackground)
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(Capsule())
            .overlay(
                Capsule().strokeBorder(isSelected ? Color.clear : color.opacity(0.28), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var masterySegmentedRow: some View {
        Picker("Estado", selection: $masteryFilter) {
            ForEach(MasteryFilter.allCases) { f in
                Text(f.rawValue).tag(f)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Verse Card

    private func verseCard(_ verse: MemorizedVerse) -> some View {
        let verseTags = verse.tagIDs.compactMap { tagMap[$0] }

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text(verse.reference)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(RemaBrand.accent)

                Text(verse.versionShortName)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(RemaBrand.platformTertiaryBackground)
                    .clipShape(Capsule())

                Spacer()

                Button {
                    togglePin(verse)
                } label: {
                    Image(systemName: verse.isPinnedForWidget ? "pin.fill" : "pin")
                        .font(.subheadline)
                        .foregroundStyle(verse.isPinnedForWidget ? RemaBrand.accent : .secondary)
                }
                .buttonStyle(.plain)
                .help("Fijar como prioridad en Widgets")

                Menu {
                    Button {
                        editingVerseTags = verse
                    } label: {
                        Label("Editar etiquetas y nota", systemImage: "tag")
                    }
                    Button {
                        appState.openInReader(
                            bookId: verse.bookId,
                            chapter: verse.chapter,
                            verse: verse.verseStart,
                            versionId: verse.versionId
                        )
                    } label: {
                        Label("Leer capítulo completo", systemImage: "book")
                    }
                    Button {
                        PlatformHelpers.copyToClipboard("“\(verse.text)” — \(verse.reference) (\(verse.versionShortName))")
                    } label: {
                        Label("Copiar versículo", systemImage: "doc.on.doc")
                    }
                    Divider()
                    Button(role: .destructive) {
                        deleteVerse(verse)
                    } label: {
                        Label("Eliminar", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Text("“\(verse.text)”")
                .font(.system(size: 17, design: .serif))
                .lineSpacing(4)
                .foregroundStyle(.primary)

            if !verse.personalNote.isEmpty {
                Text(verse.personalNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RemaBrand.platformTertiaryBackground.opacity(0.6))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            // Tags strip
            if !verseTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(verseTags) { tag in
                            HStack(spacing: 4) {
                                Image(systemName: tag.icon)
                                    .font(.caption2)
                                Text(tag.name)
                                    .font(.caption2.weight(.semibold))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(hex: tag.colorHex).opacity(0.16))
                            .foregroundStyle(Color(hex: tag.colorHex))
                            .clipShape(Capsule())
                        }
                    }
                }
            }

            // Progress & CTA
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(verse.masteryStatusLabel)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(verse.masteryLevel)% · \(verse.reviewCount) repasos")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    ProgressView(value: Double(verse.masteryLevel), total: 100)
                        .tint(verse.masteryLevel >= 90 ? Color(hex: "#4E8B6E") : RemaBrand.accent)
                }

                Button {
                    practicingVerse = verse
                } label: {
                    Label("Practicar", systemImage: "play.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(RemaBrand.accent)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(RemaBrand.platformSecondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "text.badge.plus")
                .font(.largeTitle)
                .foregroundStyle(RemaBrand.accent)
            Text("No hay versículos en esta vista")
                .font(.headline)
            Text("Selecciona cualquier versículo en la Biblia o añade uno manualmente para practicarlo y mostrarlo en tus widgets.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button("Ir a la Biblia") {
                    appState.selectedTab = .bible
                }
                .buttonStyle(.borderedProminent)
                .tint(RemaBrand.accent)

                Button("Añadir manual") {
                    showManualAddSheet = true
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(30)
        .background(RemaBrand.platformSecondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func togglePin(_ verse: MemorizedVerse) {
        let newState = !verse.isPinnedForWidget
        for v in verses {
            v.isPinnedForWidget = false
        }
        verse.isPinnedForWidget = newState
        try? modelContext.save()
        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
        PlatformHelpers.lightHaptic()
    }

    private func deleteVerse(_ verse: MemorizedVerse) {
        modelContext.delete(verse)
        try? modelContext.save()
        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
    }
}
