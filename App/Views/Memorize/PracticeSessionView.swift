import SwiftUI
import SwiftData

struct PracticeSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var appState: AppState

    let verse: MemorizedVerse

    enum PracticeMode: String, CaseIterable, Identifiable {
        case hideWords = "Ocultar palabras"
        case firstLetters = "Primeras letras"
        case flashcard = "Tarjeta"
        var id: String { rawValue }
    }

    @State private var mode: PracticeMode = .hideWords
    @State private var hideLevel: Int = 25 // 0, 25, 50, 75, 100
    @State private var peekedIndices: Set<Int> = []

    // First-letter typing state
    @State private var currentWordIndex: Int = 0
    @State private var letterInput: String = ""
    @State private var wrongAttemptShake = false

    // Flashcard state
    @State private var isCardFlipped = false
    @State private var completedBanner = false

    private var tokens: [WordToken] {
        MemorizationEngine.tokenize(verse.text)
    }

    private var hiddenSet: Set<Int> {
        MemorizationEngine.hiddenTokenIndices(for: tokens, percentage: hideLevel, seed: verse.bookId * 31 + verse.verseStart)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("Modo", selection: $mode) {
                    ForEach(PracticeMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                ScrollView {
                    VStack(spacing: 18) {
                        verseHeaderPill

                        switch mode {
                        case .hideWords:
                            hideWordsPracticeView
                        case .firstLetters:
                            firstLettersPracticeView
                        case .flashcard:
                            flashcardPracticeView
                        }

                        if completedBanner {
                            completionCard
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 28)
                }

                Spacer(minLength: 0)

                ratingFooter
            }
            .padding(.top, 10)
            .background(RemaBrand.platformGroupedBackground.ignoresSafeArea())
            .navigationTitle("Practicar")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 580)
        #endif
    }

    private var verseHeaderPill: some View {
        HStack {
            Label(verse.reference, systemImage: "book.closed.fill")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(RemaBrand.accent)
            Spacer()
            Text("\(verse.versionShortName) · \(verse.masteryLevel)%")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RemaBrand.platformSecondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Mode 1: Progressive Word Hiding

    private var hideWordsPracticeView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                ForEach([0, 25, 50, 75, 100], id: \.self) { level in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            hideLevel = level
                            peekedIndices.removeAll()
                        }
                    } label: {
                        Text("\(level)%")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(hideLevel == level ? RemaBrand.accent : RemaBrand.platformSecondaryBackground)
                            .foregroundStyle(hideLevel == level ? .white : .primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Toca cualquier palabra oculta para ver una pista.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                WordWrapLayout(horizontalSpacing: 6, verticalSpacing: 10) {
                    ForEach(tokens) { token in
                        let isHidden = hiddenSet.contains(token.id) && !peekedIndices.contains(token.id)
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                if peekedIndices.contains(token.id) {
                                    peekedIndices.remove(token.id)
                                } else {
                                    peekedIndices.insert(token.id)
                                }
                            }
                            PlatformHelpers.lightHaptic()
                        } label: {
                            Text(isHidden ? "\(token.leadingPunctuation)\(token.maskedPlaceholder)\(token.trailingPunctuation)" : token.raw)
                                .font(.system(size: 20, weight: isHidden ? .semibold : .regular, design: .serif))
                                .foregroundStyle(isHidden ? RemaBrand.accent : .primary)
                                .padding(.horizontal, isHidden ? 6 : 2)
                                .padding(.vertical, 3)
                                .background(isHidden ? RemaBrand.accent.opacity(0.14) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RemaBrand.platformSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

            HStack {
                Button("Revelar todas") {
                    withAnimation {
                        peekedIndices = Set(tokens.map(\.id))
                    }
                }
                .buttonStyle(.bordered)

                Spacer()

                if hideLevel < 100 {
                    Button("Subir dificultad →") {
                        withAnimation {
                            hideLevel = min(100, hideLevel + 25)
                            peekedIndices.removeAll()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(RemaBrand.accent)
                }
            }
        }
    }

    // MARK: - Mode 2: First-Letter Recall

    private var firstLettersPracticeView: some View {
        let isFinished = currentWordIndex >= tokens.count

        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Escribe la primera letra de cada palabra")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(min(currentWordIndex, tokens.count))/\(tokens.count)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(RemaBrand.accent)
                }

                WordWrapLayout(horizontalSpacing: 6, verticalSpacing: 10) {
                    ForEach(tokens) { token in
                        let revealed = token.id < currentWordIndex
                        let isCurrent = token.id == currentWordIndex
                        Text(revealed ? token.raw : "\(token.leadingPunctuation)\(token.firstLetter)···\(token.trailingPunctuation)")
                            .font(.system(size: 19, weight: isCurrent ? .bold : .regular, design: .serif))
                            .foregroundStyle(revealed ? .primary : (isCurrent ? RemaBrand.accent : .secondary))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                isCurrent
                                    ? RemaBrand.accent.opacity(0.18)
                                    : (revealed ? Color(hex: "#4E8B6E").opacity(0.12) : RemaBrand.platformTertiaryBackground.opacity(0.6))
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RemaBrand.platformSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

            if !isFinished {
                HStack(spacing: 10) {
                    TextField("Escribe la inicial…", text: $letterInput)
                        .textFieldStyle(.roundedBorder)
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        #endif
                        .onChange(of: letterInput) { _, newValue in
                            processFirstLetterInput(newValue)
                        }

                    Button("Pista") {
                        revealNextWord()
                    }
                    .buttonStyle(.bordered)
                }
                .offset(x: wrongAttemptShake ? -6 : 0)
            } else {
                HStack {
                    Label("¡Versículo completado!", systemImage: "checkmark.seal.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color(hex: "#4E8B6E"))
                    Spacer()
                    Button("Reiniciar") {
                        currentWordIndex = 0
                        letterInput = ""
                    }
                    .buttonStyle(.bordered)
                }
                .padding(14)
                .background(Color(hex: "#4E8B6E").opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    // MARK: - Mode 3: Flashcard

    private var flashcardPracticeView: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                isCardFlipped.toggle()
            }
            PlatformHelpers.lightHaptic()
        } label: {
            VStack(spacing: 16) {
                if !isCardFlipped {
                    Spacer(minLength: 24)
                    Image(systemName: "quote.opening")
                        .font(.title)
                        .foregroundStyle(RemaBrand.accent.opacity(0.7))
                    Text(verse.reference)
                        .font(.system(size: 28, weight: .bold, design: .serif))
                        .foregroundStyle(.primary)
                    Text(verse.versionShortName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("Recítalo en voz alta y toca la tarjeta para comprobar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 12)
                    Spacer(minLength: 24)
                } else {
                    Text(verse.reference)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(RemaBrand.accent)
                    Text("“\(verse.text)”")
                        .font(.system(size: 21, design: .serif))
                        .lineSpacing(6)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.primary)
                    Text("Toca para volver al frente")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 260)
            .padding(24)
            .background(RemaBrand.platformSecondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(RemaBrand.accent.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var completionCard: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color(hex: "#4E8B6E"))
            Text("Repaso registrado · Progreso actualizado al \(verse.masteryLevel)%")
                .font(.subheadline.weight(.semibold))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: "#4E8B6E").opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Spaced Repetition Rating Footer

    private var ratingFooter: some View {
        VStack(spacing: 8) {
            Text("¿Qué tal lo recordaste?")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                ratingButton(.hard, tint: Color(hex: "#C85A4A"))
                ratingButton(.good, tint: RemaBrand.accent)
                ratingButton(.mastered, tint: Color(hex: "#4E8B6E"))
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }

    private func ratingButton(_ rating: ReviewRating, tint: Color) -> some View {
        Button {
            MemorizationEngine.applyReview(to: verse, rating: rating)
            try? modelContext.save()
            SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
            PlatformHelpers.successHaptic()
            withAnimation { completedBanner = true }
        } label: {
            VStack(spacing: 2) {
                Text(rating.rawValue)
                    .font(.subheadline.weight(.bold))
                Text("+\(rating.masteryDelta)%")
                    .font(.caption2)
                    .opacity(0.85)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(tint)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - First Letter Helpers

    private func processFirstLetterInput(_ input: String) {
        guard currentWordIndex < tokens.count else { return }
        guard let lastChar = input.trimmingCharacters(in: .whitespacesAndNewlines).last else { return }

        let typed = String(lastChar).folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let expected = tokens[currentWordIndex].normalizedFirstLetter

        if typed == expected {
            withAnimation(.easeOut(duration: 0.12)) {
                currentWordIndex += 1
            }
            PlatformHelpers.lightHaptic()
        } else {
            withAnimation(.default) { wrongAttemptShake = true }
            Task {
                try? await Task.sleep(for: .milliseconds(160))
                wrongAttemptShake = false
            }
        }
        letterInput = ""
    }

    private func revealNextWord() {
        guard currentWordIndex < tokens.count else { return }
        withAnimation { currentWordIndex += 1 }
    }
}

/// Native SwiftUI flow layout so interactive word pills wrap naturally like a paragraph.
struct WordWrapLayout: Layout {
    var horizontalSpacing: CGFloat = 6
    var verticalSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 400
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + verticalSpacing
                rowHeight = 0
            }
            x += size.width + horizontalSpacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + verticalSpacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + horizontalSpacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
