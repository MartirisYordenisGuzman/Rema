import SwiftUI
import SwiftData

struct TagManagerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState

    @Query(sort: \VerseTag.sortOrder) private var tags: [VerseTag]

    @State private var name = ""
    @State private var selectedIcon = "sparkles"
    @State private var selectedHex = "#B85D3B"

    private let iconOptions = [
        "sparkles", "leaf.fill", "sun.max.fill", "book.closed.fill",
        "flame.fill", "hands.sparkles.fill", "heart.fill", "shield.fill",
        "crown.fill", "star.fill", "cross.fill", "tag.fill"
    ]

    private let colorOptions = [
        "#B85D3B", "#C87D32", "#4E8B6E", "#D49B2A",
        "#4A6FA5", "#7C62A8", "#C45B7A", "#2F6D78"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Nueva etiqueta o temática") {
                    TextField("Nombre (ej. Ansiedad, Confianza, Familia)", text: $name)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(iconOptions, id: \.self) { icon in
                                Button {
                                    selectedIcon = icon
                                } label: {
                                    Image(systemName: icon)
                                        .font(.body)
                                        .frame(width: 36, height: 36)
                                        .background(selectedIcon == icon ? Color(hex: selectedHex) : RemaBrand.platformTertiaryBackground)
                                        .foregroundStyle(selectedIcon == icon ? .white : .primary)
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    HStack(spacing: 10) {
                        ForEach(colorOptions, id: \.self) { hex in
                            Button {
                                selectedHex = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.primary, lineWidth: selectedHex == hex ? 2.5 : 0)
                                            .padding(-2)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)

                    Button {
                        addTag()
                    } label: {
                        Label("Crear etiqueta", systemImage: "plus.circle.fill")
                            .fontWeight(.semibold)
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Section("Tus temáticas (\(tags.count))") {
                    ForEach(tags) { tag in
                        HStack(spacing: 12) {
                            Image(systemName: tag.icon)
                                .foregroundStyle(Color(hex: tag.colorHex))
                                .frame(width: 28)
                            Text(tag.name)
                                .font(.body.weight(.medium))
                            Spacer()
                            Button(role: .destructive) {
                                deleteTag(tag)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("Etiquetas y temáticas")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 500)
        #endif
    }

    private func addTag() {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let tag = VerseTag(name: clean, icon: selectedIcon, colorHex: selectedHex, sortOrder: tags.count)
        modelContext.insert(tag)
        try? modelContext.save()
        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
        name = ""
    }

    private func deleteTag(_ tag: VerseTag) {
        modelContext.delete(tag)
        try? modelContext.save()
        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
    }
}
