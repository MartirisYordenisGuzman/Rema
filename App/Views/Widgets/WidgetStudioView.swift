import SwiftUI
import SwiftData

struct WidgetStudioView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState

    @Query(sort: \MemorizedVerse.createdAt, order: .reverse) private var verses: [MemorizedVerse]
    @Query(sort: \VerseTag.sortOrder) private var tags: [VerseTag]

    @State private var previewSize: PreviewSize = .medium
    @State private var previewIndex: Int = 0
    @State private var savedFeedback = false

    enum PreviewSize: String, CaseIterable, Identifiable {
        case small = "Pequeño"
        case medium = "Mediano"
        case large = "Grande"
        case lockScreen = "Bloqueo"
        var id: String { rawValue }
    }

    private var activePool: [MemorizedVerse] {
        guard let activeTag = appState.widgetPreferences.activeTagID else { return verses }
        let filtered = verses.filter { $0.tagIDs.contains(activeTag) }
        return filtered.isEmpty ? verses : filtered
    }

    private var previewVerse: WidgetVerseSnapshot {
        if activePool.isEmpty {
            return WidgetLibrarySnapshot.sample.verses[0]
        }
        let v = activePool[previewIndex % activePool.count]
        let tagMap = Dictionary(uniqueKeysWithValues: tags.map { ($0.id, $0.name) })
        return WidgetVerseSnapshot(
            id: v.id,
            reference: v.reference,
            shortReference: v.shortReference,
            text: v.text,
            versionShortName: v.versionShortName,
            tagIDs: v.tagIDs,
            tagNames: v.tagIDs.compactMap { tagMap[$0] },
            masteryLevel: v.masteryLevel,
            reviewCount: v.reviewCount,
            isPinned: v.isPinnedForWidget,
            bookId: v.bookId,
            chapter: v.chapter,
            verseStart: v.verseStart
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                livePreviewSection
                tagAndRotationSection
                visualStyleSection
                displayOptionsSection
                setupGuideSection
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .frame(maxWidth: 880)
            .frame(maxWidth: .infinity)
        }
        .background(RemaBrand.platformGroupedBackground.ignoresSafeArea())
        .navigationTitle("Estudio de Widgets")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    syncPreferencesToWidgets()
                } label: {
                    Label(savedFeedback ? "Actualizado" : "Aplicar", systemImage: savedFeedback ? "checkmark.circle.fill" : "arrow.triangle.2.circlepath")
                }
            }
        }
        .onChange(of: appState.widgetPreferences) { _, _ in
            SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
        }
    }

    // MARK: - Live Preview

    private var livePreviewSection: some View {
        VStack(spacing: 14) {
            Picker("Tamaño", selection: $previewSize) {
                ForEach(PreviewSize.allCases) { size in
                    Text(size.rawValue).tag(size)
                }
            }
            .pickerStyle(.segmented)

            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#2B303A"), Color(hex: "#191C24")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(minHeight: 240)

                VStack(spacing: 14) {
                    widgetPreviewCanvas

                    if activePool.count > 1 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                previewIndex = (previewIndex + 1) % activePool.count
                            }
                        } label: {
                            Label("Probar siguiente versículo (\(previewIndex % max(activePool.count, 1) + 1)/\(activePool.count))", systemImage: "arrow.right.circle")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.14))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
        }
    }

    @ViewBuilder
    private var widgetPreviewCanvas: some View {
        let palette = WidgetThemePalette.palette(for: appState.widgetPreferences.defaultTheme)
        let design = appState.widgetPreferences.defaultTypography.fontDesign
        let scale = appState.widgetPreferences.fontScale

        switch previewSize {
        case .small:
            VStack(alignment: .leading, spacing: 6) {
                if appState.widgetPreferences.showTagBadge, let tag = previewVerse.tagNames.first {
                    Text(tag.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .tracking(0.8)
                        .foregroundStyle(palette.accent)
                }
                Text(previewVerse.text)
                    .font(.system(size: 13 * scale, weight: .medium, design: design))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(5)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 2)
                HStack {
                    Text(previewVerse.shortReference)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.secondaryText)
                    Spacer()
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.caption)
                        .foregroundStyle(palette.accent)
                }
            }
            .padding(14)
            .frame(width: 164, height: 164)
            .background(LinearGradient(colors: palette.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 14, y: 6)

        case .medium:
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text(previewVerse.reference)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(palette.accent)
                    if appState.widgetPreferences.showVersionBadge {
                        Text(previewVerse.versionShortName)
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(palette.badgeBackground)
                            .foregroundStyle(palette.primaryText)
                            .clipShape(Capsule())
                    }
                    Spacer()
                    if appState.widgetPreferences.showTagBadge, let tag = previewVerse.tagNames.first {
                        Text(tag)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(palette.secondaryText)
                    }
                }

                Text("“\(previewVerse.text)”")
                    .font(.system(size: 14.5 * scale, weight: .medium, design: design))
                    .lineSpacing(2)
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(3)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 2)

                HStack(spacing: 8) {
                    if appState.widgetPreferences.showMasteryBar {
                        ProgressView(value: Double(previewVerse.masteryLevel), total: 100)
                            .tint(palette.accent)
                    } else {
                        Spacer()
                    }
                    Label("Repasado", systemImage: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(palette.badgeBackground)
                        .foregroundStyle(palette.primaryText)
                        .clipShape(Capsule())
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10, weight: .bold))
                        .padding(5)
                        .background(palette.accent)
                        .foregroundStyle(.white)
                        .clipShape(Circle())
                }
            }
            .padding(16)
            .frame(maxWidth: 340)
            .frame(height: 162)
            .background(LinearGradient(colors: palette.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 14, y: 6)

        case .large:
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    if appState.widgetPreferences.showTagBadge, let tag = previewVerse.tagNames.first {
                        Label(tag, systemImage: "sparkles")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(palette.badgeBackground)
                            .foregroundStyle(palette.accent)
                            .clipShape(Capsule())
                    }
                    Spacer()
                    if appState.widgetPreferences.showVersionBadge {
                        Text(previewVerse.versionShortName)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(palette.secondaryText)
                    }
                }

                Spacer(minLength: 4)

                Text("“\(previewVerse.text)”")
                    .font(.system(size: 19 * scale, weight: .medium, design: design))
                    .lineSpacing(5)
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(7)
                    .minimumScaleFactor(0.8)

                Text("— \(previewVerse.reference)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(palette.accent)

                Spacer(minLength: 4)

                if appState.widgetPreferences.showMasteryBar {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Memorización")
                                .font(.caption2)
                                .foregroundStyle(palette.secondaryText)
                            Spacer()
                            Text("\(previewVerse.masteryLevel)%")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(palette.primaryText)
                        }
                        ProgressView(value: Double(previewVerse.masteryLevel), total: 100)
                            .tint(palette.accent)
                    }
                }

                HStack(spacing: 8) {
                    Label("Marcar repasado", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(palette.badgeBackground)
                        .foregroundStyle(palette.primaryText)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    Label("Siguiente", systemImage: "arrow.right")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(palette.accent)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .padding(18)
            .frame(maxWidth: 330)
            .frame(height: 310)
            .background(LinearGradient(colors: palette.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 14, y: 6)

        case .lockScreen:
            VStack(spacing: 14) {
                // Simulated iOS Lock Screen Clock + Inline + Rectangular + Circular widgets
                Text("\(previewVerse.shortReference) · \(previewVerse.text)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .frame(maxWidth: 260)

                Text("9:41")
                    .font(.system(size: 54, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.92))

                HStack(spacing: 12) {
                    // Rectangular Lock Screen widget
                    VStack(alignment: .leading, spacing: 2) {
                        Text(previewVerse.reference)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                        Text(previewVerse.text)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(3)
                    }
                    .padding(10)
                    .frame(width: 175, height: 64, alignment: .leading)
                    .background(Color.white.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    // Circular Lock Screen widget
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.22), lineWidth: 4)
                        Circle()
                            .trim(from: 0, to: CGFloat(max(8, previewVerse.masteryLevel)) / 100.0)
                            .stroke(Color.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 1) {
                            Image(systemName: "book.fill")
                                .font(.caption2)
                            Text("\(previewVerse.masteryLevel)%")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundStyle(.white)
                    }
                    .frame(width: 60, height: 60)
                }
            }
            .padding(.vertical, 6)
        }
    }

    // MARK: - Tag & Rotation Section

    private var tagAndRotationSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Contenido y rotación")
                .font(.title3.weight(.bold))

            VStack(spacing: 14) {
                HStack {
                    Label("Temática por defecto", systemImage: "tag.fill")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Picker("Temática", selection: $appState.widgetPreferences.activeTagID) {
                        Text("Todas las temáticas").tag(UUID?.none)
                        ForEach(tags) { tag in
                            Text(tag.name).tag(Optional(tag.id))
                        }
                    }
                    .labelsHidden()
                }

                Divider()

                HStack {
                    Label("Frecuencia de rotación", systemImage: "clock.arrow.circlepath")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Picker("Rotación", selection: $appState.widgetPreferences.rotationInterval) {
                        ForEach(WidgetRotationInterval.allCases) { interval in
                            Text(interval.displayName).tag(interval)
                        }
                    }
                    .labelsHidden()
                }
            }
            .padding(16)
            .background(RemaBrand.platformSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    // MARK: - Visual Theme & Typography

    private var visualStyleSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Estilo visual")
                .font(.title3.weight(.bold))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                ForEach(WidgetVisualTheme.allCases) { theme in
                    let p = WidgetThemePalette.palette(for: theme)
                    let isSelected = appState.widgetPreferences.defaultTheme == theme
                    Button {
                        appState.widgetPreferences.defaultTheme = theme
                    } label: {
                        VStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(LinearGradient(colors: p.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(height: 54)
                                .overlay(
                                    Text("Aa")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(p.primaryText)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(isSelected ? RemaBrand.accent : Color.gray.opacity(0.2), lineWidth: isSelected ? 2.5 : 1)
                                )
                            Text(theme.displayName)
                                .font(.caption.weight(isSelected ? .bold : .regular))
                                .foregroundStyle(isSelected ? RemaBrand.accent : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(spacing: 14) {
                Picker("Tipografía", selection: $appState.widgetPreferences.defaultTypography) {
                    ForEach(WidgetTypographyStyle.allCases) { style in
                        Text(style.displayName).tag(style)
                    }
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Escala del texto en widgets")
                            .font(.subheadline)
                        Spacer()
                        Text("\(Int(appState.widgetPreferences.fontScale * 100))%")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $appState.widgetPreferences.fontScale, in: 0.85...1.20, step: 0.05)
                        .tint(RemaBrand.accent)
                }
            }
            .padding(16)
            .background(RemaBrand.platformSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    // MARK: - Display Options

    private var displayOptionsSection: some View {
        VStack(spacing: 12) {
            Toggle("Mostrar versión bíblica (ej. RV1909)", isOn: $appState.widgetPreferences.showVersionBadge)
            Divider()
            Toggle("Mostrar etiqueta / temática", isOn: $appState.widgetPreferences.showTagBadge)
            Divider()
            Toggle("Mostrar barra de progreso de memorización", isOn: $appState.widgetPreferences.showMasteryBar)
        }
        .tint(RemaBrand.accent)
        .padding(16)
        .background(RemaBrand.platformSecondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - How to Add Widgets Guide

    private var setupGuideSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Cómo ponerlos en tu pantalla")
                .font(.title3.weight(.bold))

            VStack(alignment: .leading, spacing: 10) {
                guideStep(icon: "iphone", title: "iPhone y iPad (Inicio y Bloqueo)", detail: "Mantén presionada la pantalla de inicio o de bloqueo, toca + (Añadir) y busca Rema. Puedes mantener presionado cada widget y tocar Editar para asignarle una etiqueta específica (ej. solo Fe o Paz).")
                Divider()
                guideStep(icon: "laptopcomputer", title: "MacBook (Escritorio y Centro de Notificaciones)", detail: "Haz clic derecho en el escritorio de tu Mac → Editar widgets → busca Rema y arrástralo al escritorio.")
            }
            .padding(16)
            .background(RemaBrand.platformSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func guideStep(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(RemaBrand.accent)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func syncPreferencesToWidgets() {
        SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
        PlatformHelpers.successHaptic()
        withAnimation { savedFeedback = true }
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            withAnimation { savedFeedback = false }
        }
    }
}
