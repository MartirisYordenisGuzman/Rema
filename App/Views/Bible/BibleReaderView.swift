import SwiftUI
import SwiftData

struct BibleReaderView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState
    @ObservedObject private var bibleService = BibleService.shared

    @Query private var highlights: [VerseHighlight]
    @Query private var memorizedVerses: [MemorizedVerse]

    @State private var verses: [BibleVerse] = []
    @State private var loadSource: BibleLoadSource = .offlineBundle
    @State private var effectiveVersionId: String = "RV1909"
    @State private var isLoading = false
    @State private var errorMessage: String?

    @State private var selectedVerseNumbers: Set<Int> = []
    @State private var showBookPicker = false
    @State private var showVersionPicker = false
    @State private var showAppearanceSheet = false
    @State private var showSearchSheet = false
    @State private var showMemorizeSheet = false
    @State private var showNoteEditor = false
    @State private var noteDraft = ""
    @State private var toastMessage: String?

    private var currentBook: BibleBook {
        BibleCatalog.book(id: appState.activeBookId) ?? BibleCatalog.books[18]
    }

    private var currentVersion: BibleVersion {
        BibleVersion.find(appState.activeVersionId)
    }

    private var chapterHighlights: [Int: VerseHighlight] {
        var map: [Int: VerseHighlight] = [:]
        for h in highlights where h.bookId == appState.activeBookId && h.chapter == appState.activeChapter {
            map[h.verse] = h
        }
        return map
    }

    private var memorizedVerseNumbers: Set<Int> {
        var set = Set<Int>()
        for m in memorizedVerses where m.bookId == appState.activeBookId && m.chapter == appState.activeChapter {
            for n in m.verseStart...max(m.verseStart, m.verseEnd) {
                set.insert(n)
            }
        }
        return set
    }

    private var sortedSelectedVerses: [BibleVerse] {
        verses.filter { selectedVerseNumbers.contains($0.verse) }.sorted { $0.verse < $1.verse }
    }

    private var selectedReferenceText: String {
        guard let first = sortedSelectedVerses.first else { return "" }
        let last = sortedSelectedVerses.last?.verse ?? first.verse
        return BibleCatalog.referenceString(
            bookId: appState.activeBookId,
            chapter: appState.activeChapter,
            verseStart: first.verse,
            verseEnd: last > first.verse ? last : nil,
            languageCode: currentVersion.languageCode
        )
    }

    private var selectedCombinedText: String {
        sortedSelectedVerses.map(\.text).joined(separator: " ")
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            appState.readerTheme.backgroundColor
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topYouVersionBar

                Divider()
                    .opacity(0.25)

                if isLoading && verses.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Cargando \(currentBook.displayName(for: currentVersion.languageCode)) \(appState.activeChapter)…")
                            .font(.subheadline)
                            .foregroundStyle(appState.readerTheme.secondaryTextColor)
                    }
                    Spacer()
                } else if let errorMessage, verses.isEmpty {
                    Spacer()
                    VStack(spacing: 14) {
                        Image(systemName: "wifi.slash")
                            .font(.largeTitle)
                            .foregroundStyle(RemaBrand.accent)
                        Text(errorMessage)
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(appState.readerTheme.secondaryTextColor)
                            .padding(.horizontal, 28)
                        HStack(spacing: 12) {
                            Button("Reintentar") {
                                Task { await loadCurrentChapter(forceRefresh: true) }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(RemaBrand.accent)

                            Button("Ir a Salmos 23") {
                                appState.openInReader(bookId: 19, chapter: 23, versionId: "RV1909")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    Spacer()
                } else {
                    readerScrollView
                }
            }

            if !selectedVerseNumbers.isEmpty {
                VerseActionDock(
                    reference: selectedReferenceText,
                    combinedText: selectedCombinedText,
                    versionShortName: BibleVersion.find(effectiveVersionId).shortName,
                    hasExistingHighlight: sortedSelectedVerses.contains { chapterHighlights[$0.verse] != nil },
                    onSelectHighlight: { color in
                        applyHighlight(color)
                    },
                    onClearHighlight: {
                        clearHighlightForSelection()
                    },
                    onMemorize: {
                        showMemorizeSheet = true
                    },
                    onAddNote: {
                        if let first = sortedSelectedVerses.first,
                           let existing = chapterHighlights[first.verse] {
                            noteDraft = existing.note
                        } else {
                            noteDraft = ""
                        }
                        showNoteEditor = true
                    },
                    onCopy: {
                        let formatted = "“\(selectedCombinedText)” — \(selectedReferenceText) (\(BibleVersion.find(effectiveVersionId).shortName))"
                        PlatformHelpers.copyToClipboard(formatted)
                        showToast("Versículo copiado")
                        selectedVerseNumbers.removeAll()
                    },
                    onDismiss: {
                        withAnimation(.easeOut(duration: 0.2)) {
                            selectedVerseNumbers.removeAll()
                        }
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if let toastMessage {
                Text(toastMessage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.82))
                    .clipShape(Capsule())
                    .padding(.bottom, selectedVerseNumbers.isEmpty ? 20 : 190)
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .task(id: "\(appState.activeVersionId)-\(appState.activeBookId)-\(appState.activeChapter)") {
            selectedVerseNumbers.removeAll()
            await loadCurrentChapter(forceRefresh: false)
        }
        .sheet(isPresented: $showBookPicker) {
            BookChapterPickerSheet(
                selectedBookId: $appState.activeBookId,
                selectedChapter: $appState.activeChapter,
                languageCode: currentVersion.languageCode
            )
        }
        .sheet(isPresented: $showVersionPicker) {
            VersionPickerSheet(selectedVersionId: $appState.activeVersionId)
        }
        .sheet(isPresented: $showAppearanceSheet) {
            ReaderSettingsSheet()
        }
        .sheet(isPresented: $showSearchSheet) {
            BibleSearchSheet(versionId: appState.activeVersionId) { result in
                appState.openInReader(
                    bookId: result.bookId,
                    chapter: result.chapter,
                    verse: result.verse,
                    versionId: result.versionId
                )
            }
        }
        .sheet(isPresented: $showMemorizeSheet) {
            if let first = sortedSelectedVerses.first {
                let last = sortedSelectedVerses.last?.verse ?? first.verse
                AddToMemorizeSheet(
                    bookId: appState.activeBookId,
                    chapter: appState.activeChapter,
                    verseStart: first.verse,
                    verseEnd: last,
                    verseText: selectedCombinedText,
                    versionId: effectiveVersionId,
                    versionShortName: BibleVersion.find(effectiveVersionId).shortName
                ) {
                    selectedVerseNumbers.removeAll()
                    showToast("Añadido a Memorizar y Widgets")
                }
            }
        }
        .sheet(isPresented: $showNoteEditor) {
            noteEditorSheet
        }
    }

    // MARK: - YouVersion Top Reader Bar

    private var topYouVersionBar: some View {
        HStack(spacing: 8) {
            // Joined Book/Chapter + Version pills (signature YouVersion navigation)
            HStack(spacing: 2) {
                Button {
                    showBookPicker = true
                } label: {
                    Text("\(currentBook.displayName(for: currentVersion.languageCode)) \(appState.activeChapter)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(appState.readerTheme.textColor)
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.plain)

                Rectangle()
                    .fill(appState.readerTheme.secondaryTextColor.opacity(0.28))
                    .frame(width: 1, height: 18)

                Button {
                    showVersionPicker = true
                } label: {
                    HStack(spacing: 4) {
                        Text(BibleVersion.find(effectiveVersionId).shortName)
                            .font(.subheadline.weight(.semibold))
                        Image(systemName: "chevron.down")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(appState.readerTheme.textColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }
            .background(appState.readerTheme.barBackgroundColor)
            .clipShape(Capsule())

            Spacer()

            Button {
                showAppearanceSheet = true
            } label: {
                Text("Aa")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(appState.readerTheme.textColor)
                    .frame(width: 36, height: 36)
                    .background(appState.readerTheme.barBackgroundColor)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Tipografía y tema")

            Button {
                showSearchSheet = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(appState.readerTheme.textColor)
                    .frame(width: 36, height: 36)
                    .background(appState.readerTheme.barBackgroundColor)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Buscar en la Biblia")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Reader Scroll View

    private var readerScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Chapter Heading
                    VStack(alignment: .leading, spacing: 4) {
                        Text(currentBook.displayName(for: currentVersion.languageCode).uppercased())
                            .font(.caption.weight(.bold))
                            .tracking(1.4)
                            .foregroundStyle(RemaBrand.accent)
                        HStack(alignment: .firstTextBaseline) {
                            Text("Capítulo \(appState.activeChapter)")
                                .font(.system(size: 30, weight: .bold, design: appState.readerFont.fontDesign))
                                .foregroundStyle(appState.readerTheme.textColor)
                            Spacer()
                            Text(loadSource.rawValue)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(appState.readerTheme.secondaryTextColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(appState.readerTheme.barBackgroundColor)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.bottom, 6)

                    // Verses
                    ForEach(verses) { verse in
                        verseRow(verse)
                            .id(verse.verse)
                    }

                    // Bottom Chapter Navigation
                    chapterNavigationFooter
                        .padding(.top, 24)
                        .padding(.bottom, selectedVerseNumbers.isEmpty ? 36 : 190)
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .frame(maxWidth: 680, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: appState.scrollToVerse) { _, target in
                if let target {
                    withAnimation {
                        proxy.scrollTo(target, anchor: .center)
                    }
                    selectedVerseNumbers = [target]
                    appState.scrollToVerse = nil
                }
            }
        }
    }

    private func verseRow(_ verse: BibleVerse) -> some View {
        let isSelected = selectedVerseNumbers.contains(verse.verse)
        let highlight = chapterHighlights[verse.verse]
        let isMemorized = memorizedVerseNumbers.contains(verse.verse)

        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                if isSelected {
                    selectedVerseNumbers.remove(verse.verse)
                } else {
                    selectedVerseNumbers.insert(verse.verse)
                }
            }
            PlatformHelpers.lightHaptic()
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(verse.verse)")
                        .font(.system(size: max(11, appState.readerFontSize * 0.62), weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? RemaBrand.accent : appState.readerTheme.secondaryTextColor)
                        .frame(minWidth: 20, alignment: .trailing)

                    Text(verse.text)
                        .font(.system(size: appState.readerFontSize, design: appState.readerFont.fontDesign))
                        .lineSpacing(appState.readerLineSpacing)
                        .foregroundStyle(appState.readerTheme.textColor)
                        .underline(isSelected, pattern: .dot, color: RemaBrand.accent)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if isMemorized || (highlight != nil && !(highlight?.note.isEmpty ?? true)) {
                    HStack(spacing: 8) {
                        Spacer().frame(width: 24)
                        if isMemorized {
                            Label("En memorización", systemImage: "brain.head.profile")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(RemaBrand.accent)
                        }
                        if let note = highlight?.note, !note.isEmpty {
                            Label(note, systemImage: "note.text")
                                .font(.caption2)
                                .foregroundStyle(appState.readerTheme.secondaryTextColor)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        highlight != nil
                            ? HighlightColor.from(highlight!.colorName).readerFill(isDark: appState.readerTheme.isDark)
                            : (isSelected ? RemaBrand.accent.opacity(0.10) : Color.clear)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? RemaBrand.accent.opacity(0.55) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var chapterNavigationFooter: some View {
        HStack {
            Button {
                navigateChapter(delta: -1)
            } label: {
                Label("Anterior", systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(appState.readerTheme.textColor)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(appState.readerTheme.barBackgroundColor)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canGoPrevious)
            .opacity(canGoPrevious ? 1 : 0.4)

            Spacer()

            Button {
                navigateChapter(delta: 1)
            } label: {
                HStack(spacing: 6) {
                    Text("Siguiente")
                    Image(systemName: "chevron.right")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(appState.readerTheme.textColor)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(appState.readerTheme.barBackgroundColor)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canGoNext)
            .opacity(canGoNext ? 1 : 0.4)
        }
    }

    // MARK: - Note Editor Sheet

    private var noteEditorSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text(selectedReferenceText)
                    .font(.headline)
                    .foregroundStyle(RemaBrand.accent)
                Text("“\(selectedCombinedText)”")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)

                TextEditor(text: $noteDraft)
                    .frame(minHeight: 140)
                    .padding(8)
                    .background(RemaBrand.platformSecondaryBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Spacer()
            }
            .padding()
            .navigationTitle("Nota personal")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { showNoteEditor = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        saveNoteForSelection()
                        showNoteEditor = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Helpers

    private var canGoPrevious: Bool {
        appState.activeChapter > 1 || appState.activeBookId > 1
    }

    private var canGoNext: Bool {
        appState.activeChapter < currentBook.chapters || appState.activeBookId < 66
    }

    private func navigateChapter(delta: Int) {
        if delta < 0 {
            if appState.activeChapter > 1 {
                appState.activeChapter -= 1
            } else if let prevBook = BibleCatalog.book(id: appState.activeBookId - 1) {
                appState.activeBookId = prevBook.id
                appState.activeChapter = prevBook.chapters
            }
        } else {
            if appState.activeChapter < currentBook.chapters {
                appState.activeChapter += 1
            } else if let nextBook = BibleCatalog.book(id: appState.activeBookId + 1) {
                appState.activeBookId = nextBook.id
                appState.activeChapter = 1
            }
        }
    }

    private func loadCurrentChapter(forceRefresh: Bool) async {
        isLoading = true
        errorMessage = nil
        do {
            let loaded = try await bibleService.loadChapter(
                versionId: appState.activeVersionId,
                bookId: appState.activeBookId,
                chapter: appState.activeChapter,
                forceRefresh: forceRefresh
            )
            verses = loaded.verses
            loadSource = loaded.source
            effectiveVersionId = loaded.versionId
        } catch {
            verses = []
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func applyHighlight(_ color: HighlightColor) {
        for v in sortedSelectedVerses {
            if let existing = chapterHighlights[v.verse] {
                existing.colorName = color.rawValue
                existing.updatedAt = Date()
            } else {
                let item = VerseHighlight(
                    bookId: appState.activeBookId,
                    chapter: appState.activeChapter,
                    verse: v.verse,
                    versionId: effectiveVersionId,
                    colorName: color.rawValue
                )
                modelContext.insert(item)
            }
        }
        try? modelContext.save()
        PlatformHelpers.lightHaptic()
        showToast("Subrayado guardado")
    }

    private func clearHighlightForSelection() {
        for v in sortedSelectedVerses {
            if let existing = chapterHighlights[v.verse] {
                modelContext.delete(existing)
            }
        }
        try? modelContext.save()
        selectedVerseNumbers.removeAll()
        showToast("Subrayado eliminado")
    }

    private func saveNoteForSelection() {
        guard let first = sortedSelectedVerses.first else { return }
        if let existing = chapterHighlights[first.verse] {
            existing.note = noteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.updatedAt = Date()
        } else {
            let item = VerseHighlight(
                bookId: appState.activeBookId,
                chapter: appState.activeChapter,
                verse: first.verse,
                versionId: effectiveVersionId,
                colorName: HighlightColor.amber.rawValue,
                note: noteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            modelContext.insert(item)
        }
        try? modelContext.save()
        selectedVerseNumbers.removeAll()
        showToast("Nota guardada")
    }

    private func showToast(_ message: String) {
        withAnimation { toastMessage = message }
        Task {
            try? await Task.sleep(for: .seconds(2.0))
            withAnimation {
                if toastMessage == message { toastMessage = nil }
            }
        }
    }
}
