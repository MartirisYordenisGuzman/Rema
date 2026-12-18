import SwiftUI

struct BookChapterPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedBookId: Int
    @Binding var selectedChapter: Int
    let languageCode: String

    @State private var selectedTestament: Testament = .old
    @State private var searchQuery = ""
    @State private var expandedBookId: Int? = nil

    private var filteredBooks: [BibleBook] {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            let needle = trimmed.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            return BibleCatalog.books.filter {
                $0.nameES.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).contains(needle)
                || $0.nameEN.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).contains(needle)
            }
        }
        return BibleCatalog.books.filter { $0.testament == selectedTestament }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Testamento", selection: $selectedTestament) {
                    ForEach(Testament.allCases) { t in
                        Text(t.displayName).tag(t)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 10)

                List {
                    ForEach(filteredBooks) { book in
                        Section {
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    expandedBookId = (expandedBookId == book.id) ? nil : book.id
                                }
                            } label: {
                                HStack {
                                    Text(book.displayName(for: languageCode))
                                        .font(.body.weight(book.id == selectedBookId ? .bold : .medium))
                                        .foregroundStyle(book.id == selectedBookId ? RemaBrand.accent : .primary)
                                    Spacer()
                                    Text("\(book.chapters) cap.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Image(systemName: expandedBookId == book.id ? "chevron.up" : "chevron.down")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .buttonStyle(.plain)

                            if expandedBookId == book.id {
                                LazyVGrid(
                                    columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6),
                                    spacing: 8
                                ) {
                                    ForEach(1...book.chapters, id: \.self) { chap in
                                        let isCurrent = (book.id == selectedBookId && chap == selectedChapter)
                                        Button {
                                            selectedBookId = book.id
                                            selectedChapter = chap
                                            dismiss()
                                        } label: {
                                            Text("\(chap)")
                                                .font(.subheadline.weight(isCurrent ? .bold : .medium))
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 9)
                                                .background(
                                                    isCurrent
                                                        ? RemaBrand.accent
                                                        : RemaBrand.platformTertiaryBackground
                                                )
                                                .foregroundStyle(isCurrent ? .white : .primary)
                                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.vertical, 6)
                            }
                        }
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #endif
            }
            .searchable(text: $searchQuery, prompt: "Buscar libro (ej. Salmos, Juan)")
            .navigationTitle("Libros y capítulos")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .onAppear {
                if let current = BibleCatalog.book(id: selectedBookId) {
                    selectedTestament = current.testament
                    expandedBookId = current.id
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 540)
        #endif
    }
}
