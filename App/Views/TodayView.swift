import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState

    @Query(sort: \MemorizedVerse.createdAt, order: .reverse) private var memorizedVerses: [MemorizedVerse]
    @Query(sort: \VerseTag.sortOrder) private var tags: [VerseTag]
    @Query(sort: \VerseHighlight.updatedAt, order: .reverse) private var highlights: [VerseHighlight]

    @State private var practicingVerse: MemorizedVerse?

    private var focusVerse: MemorizedVerse? {
        if let pinned = memorizedVerses.first(where: { $0.isPinnedForWidget }) {
            return pinned
        }
        guard !memorizedVerses.isEmpty else { return nil }
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return memorizedVerses[dayIndex % memorizedVerses.count]
    }

    private var averageMastery: Int {
        guard !memorizedVerses.isEmpty else { return 0 }
        let total = memorizedVerses.reduce(0) { $0 + $1.masteryLevel }
        return total / memorizedVerses.count
    }

    private var masteredCount: Int {
        memorizedVerses.filter { $0.masteryLevel >= 90 }.count
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Buenos días"
        case 12..<19: return "Buenas tardes"
        default: return "Buenas noches"
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                headerSection
                heroVerseCard
                statsRow
                themesStrip
                widgetLivePreviewCard
                if !highlights.isEmpty {
                    recentHighlightsSection
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 32)
            .frame(maxWidth: 880)
            .frame(maxWidth: .infinity)
        }
        .background(RemaBrand.platformGroupedBackground.ignoresSafeArea())
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    appState.showSettingsSheet = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.body.weight(.medium))
                }
                .accessibilityLabel("Ajustes")
            }
        }
        .sheet(item: $practicingVerse) { verse in
            PracticeSessionView(verse: verse)
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(greeting.uppercased())
                    .font(.caption.weight(.semibold))
                    .tracking(1.1)
                    .foregroundStyle(.secondary)
                Text("Rema")
                    .font(.system(size: 32, weight: .bold, design: .serif))
            }
            Spacer()
            streakBadge
        }
    }

    private var streakBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "flame.fill")
                .foregroundStyle(MemorizationEngine.practicedToday ? Color.orange : Color.secondary)
            Text("\(MemorizationEngine.currentStreak)")
                .font(.subheadline.weight(.bold))
            Text(MemorizationEngine.currentStreak == 1 ? "día" : "días")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(RemaBrand.platformSecondaryBackground)
        .clipShape(Capsule())
    }

    // MARK: - YouVersion-inspired Hero Focus Verse Card

    @ViewBuilder
    private var heroVerseCard: some View {
        if let verse = focusVerse {
            let palette = WidgetThemePalette.palette(for: appState.widgetPreferences.defaultTheme)
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label(
                        verse.isPinnedForWidget ? "ENFOQUE FIJADO" : "VERSÍCULO DEL DÍA",
                        systemImage: verse.isPinnedForWidget ? "pin.fill" : "sparkles"
                    )
                    .font(.caption2.weight(.bold))
                    .tracking(1.0)
                    .foregroundStyle(palette.secondaryText)

                    Spacer()

                    Text(verse.versionShortName)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(palette.badgeBackground)
                        .foregroundStyle(palette.primaryText)
                        .clipShape(Capsule())
                }

                Text("“\(verse.text)”")
                    .font(.system(size: 22, weight: .medium, design: .serif))
                    .lineSpacing(6)
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                HStack {
                    Text(verse.reference)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.accent)
                    Spacer()
                    Text("\(verse.masteryLevel)% dominado")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.secondaryText)
                }

                // Mastery progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(palette.badgeBackground)
                        Capsule()
                            .fill(palette.accent)
                            .frame(width: geo.size.width * CGFloat(max(4, verse.masteryLevel)) / 100.0)
                    }
                }
                .frame(height: 5)

                // YouVersion-style quick action row
                HStack(spacing: 10) {
                    Button {
                        practicingVerse = verse
                    } label: {
                        Label("Practicar ahora", systemImage: "brain.head.profile")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(palette.accent)
                            .foregroundStyle(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        MemorizationEngine.applyReview(to: verse, rating: .good)
                        try? modelContext.save()
                        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
                        PlatformHelpers.successHaptic()
                    } label: {
                        Label("Repasado", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(palette.badgeBackground)
                            .foregroundStyle(palette.primaryText)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.openInReader(
                            bookId: verse.bookId,
                            chapter: verse.chapter,
                            verse: verse.verseStart,
                            versionId: verse.versionId
                        )
                    } label: {
                        Image(systemName: "book.pages")
                            .font(.subheadline.weight(.semibold))
                            .padding(10)
                            .background(palette.badgeBackground)
                            .foregroundStyle(palette.primaryText)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .help("Abrir capítulo en la Biblia")
                }
            }
            .padding(20)
            .background(
                LinearGradient(
                    colors: palette.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(palette.secondaryText.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "book.closed.fill")
                    .font(.largeTitle)
                    .foregroundStyle(RemaBrand.accent)
                Text("Comienza a guardar la Palabra")
                    .font(.headline)
                Text("Abre la Biblia, toca cualquier versículo y presiona Memorizar para verlo en tus widgets.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Abrir la Biblia") {
                    appState.selectedTab = .bible
                }
                .buttonStyle(.borderedProminent)
                .tint(RemaBrand.accent)
            }
            .frame(maxWidth: .infinity)
            .padding(28)
            .background(RemaBrand.platformSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        HStack(spacing: 12) {
            statTile(title: "En estudio", value: "\(memorizedVerses.count)", icon: "text.quote", tint: RemaBrand.accent)
            statTile(title: "Dominados", value: "\(masteredCount)", icon: "checkmark.seal.fill", tint: Color(hex: "#4E8B6E"))
            statTile(title: "Promedio", value: "\(averageMastery)%", icon: "chart.line.uptrend.xyaxis", tint: Color(hex: "#4A6FA5"))
        }
    }

    private func statTile(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.title2.weight(.bold))
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RemaBrand.platformSecondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: - Themes / Tags Strip

    private var themesStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Temáticas")
                    .font(.title3.weight(.bold))
                Spacer()
                Button("Ver todas") {
                    appState.openTagInLibrary(nil)
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(RemaBrand.accent)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(tags) { tag in
                        let count = memorizedVerses.filter { $0.tagIDs.contains(tag.id) }.count
                        Button {
                            appState.openTagInLibrary(tag.id)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: tag.icon)
                                    .font(.subheadline)
                                    .foregroundStyle(Color(hex: tag.colorHex))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(tag.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("\(count) \(count == 1 ? "versículo" : "versículos")")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(RemaBrand.platformSecondaryBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(Color(hex: tag.colorHex).opacity(0.28), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Widget Quick Banner

    private var widgetLivePreviewCard: some View {
        Button {
            appState.selectedTab = .widgets
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(RemaBrand.accent.opacity(0.14))
                        .frame(width: 48, height: 48)
                    Image(systemName: "rectangle.grid.2x2.fill")
                        .font(.title3)
                        .foregroundStyle(RemaBrand.accent)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Widgets de Inicio y Bloqueo")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                    Text("Rotación \(appState.widgetPreferences.rotationInterval.displayName.lowercased()) · Tema \(appState.widgetPreferences.defaultTheme.displayName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(RemaBrand.platformSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Recent Highlights

    private var recentHighlightsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Subrayados recientes")
                .font(.title3.weight(.bold))

            VStack(spacing: 8) {
                ForEach(Array(highlights.prefix(4))) { item in
                    let ref = BibleCatalog.referenceString(
                        bookId: item.bookId,
                        chapter: item.chapter,
                        verseStart: item.verse
                    )
                    Button {
                        appState.openInReader(
                            bookId: item.bookId,
                            chapter: item.chapter,
                            verse: item.verse,
                            versionId: item.versionId
                        )
                    } label: {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(HighlightColor.from(item.colorName).swatchColor)
                                .frame(width: 12, height: 12)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ref)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                if !item.note.isEmpty {
                                    Text(item.note)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                            Spacer()
                            Text(BibleVersion.find(item.versionId).shortName)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .background(RemaBrand.platformSecondaryBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
