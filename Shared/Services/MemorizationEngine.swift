import Foundation

public struct WordToken: Identifiable, Hashable, Sendable {
    public let id: Int
    public let raw: String
    public let leadingPunctuation: String
    public let coreWord: String
    public let trailingPunctuation: String

    public var firstLetter: String {
        guard let first = coreWord.first else { return "" }
        return String(first)
    }

    public var normalizedFirstLetter: String {
        firstLetter.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
    }

    public var maskedPlaceholder: String {
        let len = max(3, coreWord.count)
        return String(repeating: "_", count: min(len, 10))
    }
}

public enum ReviewRating: String, CaseIterable, Identifiable, Sendable {
    case hard = "Difícil"
    case good = "Bien"
    case mastered = "Dominado"

    public var id: String { rawValue }

    public var masteryDelta: Int {
        switch self {
        case .hard: return 5
        case .good: return 15
        case .mastered: return 28
        }
    }

    public var nextIntervalDays: Int {
        switch self {
        case .hard: return 1
        case .good: return 3
        case .mastered: return 7
        }
    }
}

public enum MemorizationEngine {
    public static func tokenize(_ text: String) -> [WordToken] {
        let parts = text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }

        return parts.enumerated().map { index, raw in
            var startIdx = raw.startIndex
            var endIdx = raw.endIndex

            while startIdx < endIdx && !raw[startIdx].isLetter && !raw[startIdx].isNumber {
                startIdx = raw.index(after: startIdx)
            }
            while endIdx > startIdx {
                let prev = raw.index(before: endIdx)
                if !raw[prev].isLetter && !raw[prev].isNumber {
                    endIdx = prev
                } else {
                    break
                }
            }

            let leading = String(raw[raw.startIndex..<startIdx])
            let core = String(raw[startIdx..<endIdx])
            let trailing = String(raw[endIdx..<raw.endIndex])

            return WordToken(
                id: index,
                raw: raw,
                leadingPunctuation: leading,
                coreWord: core.isEmpty ? raw : core,
                trailingPunctuation: trailing
            )
        }
    }

    /// Deterministically hides `percentage` (0...100) of words in a balanced pattern
    /// so the user experiences smooth progressive memorization.
    public static func hiddenTokenIndices(for tokens: [WordToken], percentage: Int, seed: Int = 42) -> Set<Int> {
        let clamped = max(0, min(100, percentage))
        guard clamped > 0, !tokens.isEmpty else { return [] }
        if clamped >= 100 {
            return Set(tokens.map(\.id))
        }

        let targetCount = Int(round(Double(tokens.count) * Double(clamped) / 100.0))
        // Deterministic pseudo-random permutation weighted so key longer words hide smoothly
        let ranked = tokens.indices.sorted { a, b in
            let hashA = ((a &* 2654435761) ^ (seed &* 40503)) & 0xFFFF
            let hashB = ((b &* 2654435761) ^ (seed &* 40503)) & 0xFFFF
            return hashA < hashB
        }
        return Set(ranked.prefix(targetCount))
    }

    public static func applyReview(to verse: MemorizedVerse, rating: ReviewRating) {
        verse.reviewCount += 1
        verse.masteryLevel = min(100, max(0, verse.masteryLevel + rating.masteryDelta))
        verse.lastReviewedAt = Date()
        let baseDays = rating.nextIntervalDays
        let bonusDays = verse.masteryLevel >= 90 ? 7 : 0
        verse.nextReviewAt = Calendar.current.date(byAdding: .day, value: baseDays + bonusDays, to: Date()) ?? Date()
        recordPracticeActivity()
    }

    // MARK: - Daily Streak

    public static var currentStreak: Int {
        let defaults = UserDefaults.standard
        let saved = defaults.integer(forKey: RemaStorageConfig.streakCountKey)
        guard let lastDay = defaults.object(forKey: RemaStorageConfig.lastPracticeDayKey) as? Date else {
            return saved
        }
        let cal = Calendar.current
        if cal.isDateInToday(lastDay) || cal.isDateInYesterday(lastDay) {
            return saved
        }
        return 0
    }

    public static var practicedToday: Bool {
        guard let lastDay = UserDefaults.standard.object(forKey: RemaStorageConfig.lastPracticeDayKey) as? Date else {
            return false
        }
        return Calendar.current.isDateInToday(lastDay)
    }

    public static func recordPracticeActivity() {
        let defaults = UserDefaults.standard
        let cal = Calendar.current
        let today = Date()

        if let lastDay = defaults.object(forKey: RemaStorageConfig.lastPracticeDayKey) as? Date {
            if cal.isDateInToday(lastDay) {
                return
            } else if cal.isDateInYesterday(lastDay) {
                let next = defaults.integer(forKey: RemaStorageConfig.streakCountKey) + 1
                defaults.set(next, forKey: RemaStorageConfig.streakCountKey)
            } else {
                defaults.set(1, forKey: RemaStorageConfig.streakCountKey)
            }
        } else {
            defaults.set(1, forKey: RemaStorageConfig.streakCountKey)
        }
        defaults.set(today, forKey: RemaStorageConfig.lastPracticeDayKey)
    }
}
