import Foundation

public enum WidgetVisualTheme: String, Codable, CaseIterable, Identifiable, Sendable {
    case parchment = "parchment"
    case midnight = "midnight"
    case olive = "olive"
    case terracotta = "terracotta"
    case minimal = "minimal"
    case ocean = "ocean"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .parchment: return "Pergamino"
        case .midnight: return "Noche Serena"
        case .olive: return "Olivo"
        case .terracotta: return "Terracota"
        case .minimal: return "Minimalista"
        case .ocean: return "Océano"
        }
    }
}

public enum WidgetTypographyStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case serif = "serif"
    case modern = "modern"
    case rounded = "rounded"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .serif: return "Editorial Serif"
        case .modern: return "Moderna"
        case .rounded: return "Suave"
        }
    }
}

public enum WidgetRotationInterval: String, Codable, CaseIterable, Identifiable, Sendable {
    case everyHour = "1h"
    case everyThreeHours = "3h"
    case everySixHours = "6h"
    case daily = "24h"
    case manual = "manual"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .everyHour: return "Cada hora"
        case .everyThreeHours: return "Cada 3 horas"
        case .everySixHours: return "Cada 6 horas"
        case .daily: return "Cada día"
        case .manual: return "Manual"
        }
    }

    public var intervalSeconds: TimeInterval? {
        switch self {
        case .everyHour: return 3600
        case .everyThreeHours: return 3 * 3600
        case .everySixHours: return 6 * 3600
        case .daily: return 24 * 3600
        case .manual: return nil
        }
    }
}

public struct WidgetTagSnapshot: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let name: String
    public let icon: String
    public let colorHex: String

    public init(id: UUID, name: String, icon: String, colorHex: String) {
        self.id = id
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
    }
}

public struct WidgetVerseSnapshot: Codable, Identifiable, Hashable, Sendable {
    public let id: UUID
    public let reference: String
    public let shortReference: String
    public let text: String
    public let versionShortName: String
    public let tagIDs: [UUID]
    public let tagNames: [String]
    public let masteryLevel: Int
    public let reviewCount: Int
    public let isPinned: Bool
    public let bookId: Int
    public let chapter: Int
    public let verseStart: Int

    public init(
        id: UUID,
        reference: String,
        shortReference: String,
        text: String,
        versionShortName: String,
        tagIDs: [UUID],
        tagNames: [String],
        masteryLevel: Int,
        reviewCount: Int,
        isPinned: Bool,
        bookId: Int,
        chapter: Int,
        verseStart: Int
    ) {
        self.id = id
        self.reference = reference
        self.shortReference = shortReference
        self.text = text
        self.versionShortName = versionShortName
        self.tagIDs = tagIDs
        self.tagNames = tagNames
        self.masteryLevel = masteryLevel
        self.reviewCount = reviewCount
        self.isPinned = isPinned
        self.bookId = bookId
        self.chapter = chapter
        self.verseStart = verseStart
    }
}

public struct WidgetPreferences: Codable, Hashable, Sendable {
    public var defaultTheme: WidgetVisualTheme = .parchment
    public var defaultTypography: WidgetTypographyStyle = .serif
    public var rotationInterval: WidgetRotationInterval = .everyThreeHours
    public var activeTagID: UUID? = nil
    public var showVersionBadge: Bool = true
    public var showTagBadge: Bool = true
    public var showMasteryBar: Bool = true
    public var fontScale: Double = 1.0  // 0.85 ... 1.25

    public init() {}
}

public struct WidgetLibrarySnapshot: Codable, Sendable {
    public var verses: [WidgetVerseSnapshot]
    public var tags: [WidgetTagSnapshot]
    public var preferences: WidgetPreferences
    public var manualIndex: Int
    public var pendingReviewedVerseIDs: [UUID]
    public var updatedAt: Date

    public init(
        verses: [WidgetVerseSnapshot] = [],
        tags: [WidgetTagSnapshot] = [],
        preferences: WidgetPreferences = WidgetPreferences(),
        manualIndex: Int = 0,
        pendingReviewedVerseIDs: [UUID] = [],
        updatedAt: Date = Date()
    ) {
        self.verses = verses
        self.tags = tags
        self.preferences = preferences
        self.manualIndex = manualIndex
        self.pendingReviewedVerseIDs = pendingReviewedVerseIDs
        self.updatedAt = updatedAt
    }

    public func filteredVerses(forTagID tagID: UUID?) -> [WidgetVerseSnapshot] {
        guard let tagID else { return verses }
        let matches = verses.filter { $0.tagIDs.contains(tagID) }
        return matches.isEmpty ? verses : matches
    }

    public static let sample = WidgetLibrarySnapshot(
        verses: [
            WidgetVerseSnapshot(
                id: UUID(),
                reference: "Filipenses 4:13",
                shortReference: "Fil 4:13",
                text: "Todo lo puedo en Cristo que me fortalece.",
                versionShortName: "RV1909",
                tagIDs: [],
                tagNames: ["Fe", "Ánimo"],
                masteryLevel: 65,
                reviewCount: 4,
                isPinned: true,
                bookId: 50,
                chapter: 4,
                verseStart: 13
            ),
            WidgetVerseSnapshot(
                id: UUID(),
                reference: "Salmos 23:1",
                shortReference: "Sal 23:1",
                text: "Jehová es mi pastor; nada me faltará.",
                versionShortName: "RV1909",
                tagIDs: [],
                tagNames: ["Paz", "Promesas"],
                masteryLevel: 80,
                reviewCount: 7,
                isPinned: false,
                bookId: 19,
                chapter: 23,
                verseStart: 1
            )
        ],
        tags: [
            WidgetTagSnapshot(id: UUID(), name: "Fe", icon: "sparkles", colorHex: "#C87D32"),
            WidgetTagSnapshot(id: UUID(), name: "Paz", icon: "leaf.fill", colorHex: "#4E8B6E")
        ],
        preferences: WidgetPreferences(),
        manualIndex: 0,
        pendingReviewedVerseIDs: [],
        updatedAt: Date()
    )
}
