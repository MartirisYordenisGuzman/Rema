import SwiftUI
import SwiftData

struct AddToMemorizeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState

    @Query(sort: \VerseTag.sortOrder) private var tags: [VerseTag]

    let bookId: Int
    let chapter: Int
    let verseStart: Int
    let verseEnd: Int
    let verseText: String
    let versionId: String
    let versionShortName: String
    let onSaved: () -> Void

    @State private var selectedTagIDs: Set<UUID> = []
    @State private var personalNote = ""
    @State private var pinForWidget = false
    @State private var newTagName = ""

    private var reference: String {
        BibleCatalog.referenceString(
            bookId: bookId,
            chapter: chapter,
            verseStart: verseStart,
            verseEnd: verseEnd > verseStart ? verseEnd : nil
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Versículo seleccionado") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(reference)
                                .font(.headline)
                                .foregroundStyle(RemaBrand.accent)
                            Spacer()
                            Text(versionShortName)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        Text("“\(verseText)”")
                            .font(.system(size: 16, design: .serif))
                            .lineSpacing(4)
                    }
                    .padding(.vertical, 4)
                }

                Section("Etiquetas y temáticas (para filtrar tus widgets)") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], spacing: 8) {
                        ForEach(tags) { tag in
                            let isOn = selectedTagIDs.contains(tag.id)
                            Button {
                                if isOn {
                                    selectedTagIDs.remove(tag.id)
                                } else {
                                    selectedTagIDs.insert(tag.id)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: tag.icon)
                                        .font(.caption)
                                    Text(tag.name)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 10)
                                .background(isOn ? Color(hex: tag.colorHex) : Color(hex: tag.colorHex).opacity(0.14))
                                .foregroundStyle(isOn ? .white : Color(hex: tag.colorHex))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)

                    HStack {
                        TextField("Crear nueva etiqueta (ej. Identidad)", text: $newTagName)
                        Button("Añadir") {
                            createQuickTag()
                        }
                        .disabled(newTagName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }

                Section("Opciones de Widget y nota") {
                    Toggle("Fijar como versículo principal en Widgets", isOn: $pinForWidget)
                        .tint(RemaBrand.accent)
                    TextField("Nota o motivo para memorizarlo (opcional)", text: $personalNote, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Memorizar versículo")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        saveMemorizedVerse()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 500)
        #endif
    }

    private func createQuickTag() {
        let trimmed = newTagName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let tag = VerseTag(
            name: trimmed,
            icon: "tag.fill",
            colorHex: "#B85D3B",
            sortOrder: tags.count
        )
        modelContext.insert(tag)
        try? modelContext.save()
        selectedTagIDs.insert(tag.id)
        newTagName = ""
    }

    private func saveMemorizedVerse() {
        if pinForWidget {
            let existing = (try? modelContext.fetch(FetchDescriptor<MemorizedVerse>())) ?? []
            for v in existing { v.isPinnedForWidget = false }
        }

        let entry = MemorizedVerse(
            bookId: bookId,
            chapter: chapter,
            verseStart: verseStart,
            verseEnd: verseEnd,
            text: verseText,
            versionId: versionId,
            versionShortName: versionShortName,
            tagIDs: Array(selectedTagIDs),
            personalNote: personalNote.trimmingCharacters(in: .whitespacesAndNewlines),
            isPinnedForWidget: pinForWidget
        )
        modelContext.insert(entry)
        try? modelContext.save()
        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
        PlatformHelpers.successHaptic()
        onSaved()
        dismiss()
    }
}

struct EditMemorizedVerseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState

    @Query(sort: \VerseTag.sortOrder) private var tags: [VerseTag]

    let verse: MemorizedVerse
    @State private var selectedTagIDs: Set<UUID> = []
    @State private var noteText = ""
    @State private var isPinned = false

    var body: some View {
        NavigationStack {
            Form {
                Section(verse.reference) {
                    Text("“\(verse.text)”")
                        .font(.system(size: 16, design: .serif))
                }

                Section("Etiquetas") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], spacing: 8) {
                        ForEach(tags) { tag in
                            let isOn = selectedTagIDs.contains(tag.id)
                            Button {
                                if isOn { selectedTagIDs.remove(tag.id) } else { selectedTagIDs.insert(tag.id) }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: tag.icon)
                                        .font(.caption)
                                    Text(tag.name)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .padding(.horizontal, 10)
                                .background(isOn ? Color(hex: tag.colorHex) : Color(hex: tag.colorHex).opacity(0.14))
                                .foregroundStyle(isOn ? .white : Color(hex: tag.colorHex))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Widget y nota") {
                    Toggle("Fijar en Widgets", isOn: $isPinned)
                        .tint(RemaBrand.accent)
                    TextField("Nota personal", text: $noteText, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle("Editar versículo")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        verse.tagIDs = Array(selectedTagIDs)
                        verse.personalNote = noteText.trimmingCharacters(in: .whitespacesAndNewlines)
                        verse.isPinnedForWidget = isPinned
                        try? modelContext.save()
                        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                selectedTagIDs = Set(verse.tagIDs)
                noteText = verse.personalNote
                isPinned = verse.isPinnedForWidget
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 460)
        #endif
    }
}

struct ManualAddVerseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState
    @Query(sort: \VerseTag.sortOrder) private var tags: [VerseTag]

    @State private var selectedBookId = 19
    @State private var chapter = 23
    @State private var verseStart = 1
    @State private var verseEnd = 1
    @State private var versionShortName = "RVR1960"
    @State private var verseText = ""
    @State private var selectedTagIDs: Set<UUID> = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Referencia") {
                    Picker("Libro", selection: $selectedBookId) {
                        ForEach(BibleCatalog.books) { book in
                            Text(book.nameES).tag(book.id)
                        }
                    }
                    Stepper("Capítulo: \(chapter)", value: $chapter, in: 1...150)
                    Stepper("Versículo inicial: \(verseStart)", value: $verseStart, in: 1...176)
                    Stepper("Versículo final: \(verseEnd)", value: $verseEnd, in: verseStart...176)
                    TextField("Versión (ej. RVR1960, NVI, NTV)", text: $versionShortName)
                }

                Section("Texto del versículo") {
                    TextEditor(text: $verseText)
                        .frame(minHeight: 110)
                }

                Section("Etiquetas") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 8)], spacing: 8) {
                        ForEach(tags) { tag in
                            let isOn = selectedTagIDs.contains(tag.id)
                            Button {
                                if isOn { selectedTagIDs.remove(tag.id) } else { selectedTagIDs.insert(tag.id) }
                            } label: {
                                Text(tag.name)
                                    .font(.caption.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 7)
                                    .background(isOn ? Color(hex: tag.colorHex) : Color(hex: tag.colorHex).opacity(0.14))
                                    .foregroundStyle(isOn ? .white : Color(hex: tag.colorHex))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("Nuevo versículo")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let cleanText = verseText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanText.isEmpty else { return }
                        let item = MemorizedVerse(
                            bookId: selectedBookId,
                            chapter: chapter,
                            verseStart: verseStart,
                            verseEnd: max(verseStart, verseEnd),
                            text: cleanText,
                            versionId: versionShortName.uppercased(),
                            versionShortName: versionShortName.isEmpty ? "RV1909" : versionShortName,
                            tagIDs: Array(selectedTagIDs)
                        )
                        modelContext.insert(item)
                        try? modelContext.save()
                        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(verseText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 520)
        #endif
    }
}
