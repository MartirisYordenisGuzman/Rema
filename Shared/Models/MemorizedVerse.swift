import Foundation
import SwiftData

@Model
public final class VerseTag {
    public var id: UUID = UUID()
    public var name: String = ""
    public var icon: String = "tag.fill"
    public var colorHex: String = "#C97A40"
    public var sortOrder: Int = 0
    public var createdAt: Date = Date()

    public init(
        id: UUID = UUID(),
        name: String,
        icon: String = "tag.fill",
        colorHex: String = "#C97A40",
        sortOrder: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }

    public static let starterPresets: [(name: String, icon: String, colorHex: String)] = [
        ("Fe", "sparkles", "#C87D32"),
        ("Paz", "leaf.fill", "#4E8B6E"),
        ("Promesas", "sun.max.fill", "#D49B2A"),
        ("Sabiduría", "book.closed.fill", "#4A6FA5"),
        ("Ánimo", "flame.fill", "#C85A4A"),
        ("Oración", "hands.sparkles.fill", "#7C62A8"),
        ("Amor", "heart.fill", "#C45B7A")
    ]
}

@Model
public final class MemorizedVerse {
    public var id: UUID = UUID()
    public var bookId: Int = 19
    public var chapter: Int = 23
    public var verseStart: Int = 1
    public var verseEnd: Int = 1
    public var text: String = ""
    public var versionId: String = "RV1909"
    public var versionShortName: String = "RV1909"
    public var tagIDsRaw: String = ""
    public var personalNote: String = ""
    public var masteryLevel: Int = 0       // 0...100
    public var reviewCount: Int = 0
    public var lastReviewedAt: Date?
    public var nextReviewAt: Date = Date()
    public var isPinnedForWidget: Bool = false
    public var createdAt: Date = Date()

    public init(
        id: UUID = UUID(),
        bookId: Int,
        chapter: Int,
        verseStart: Int,
        verseEnd: Int? = nil,
        text: String,
        versionId: String,
        versionShortName: String,
        tagIDs: [UUID] = [],
        personalNote: String = "",
        masteryLevel: Int = 0,
        reviewCount: Int = 0,
        lastReviewedAt: Date? = nil,
        nextReviewAt: Date = Date(),
        isPinnedForWidget: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.bookId = bookId
        self.chapter = chapter
        self.verseStart = verseStart
        self.verseEnd = verseEnd ?? verseStart
        self.text = text
        self.versionId = versionId
        self.versionShortName = versionShortName
        self.tagIDsRaw = tagIDs.map(\.uuidString).joined(separator: ",")
        self.personalNote = personalNote
        self.masteryLevel = masteryLevel
        self.reviewCount = reviewCount
        self.lastReviewedAt = lastReviewedAt
        self.nextReviewAt = nextReviewAt
        self.isPinnedForWidget = isPinnedForWidget
        self.createdAt = createdAt
    }

    public var tagIDs: [UUID] {
        get {
            tagIDsRaw
                .split(separator: ",")
                .compactMap { UUID(uuidString: String($0)) }
        }
        set {
            tagIDsRaw = newValue.map(\.uuidString).joined(separator: ",")
        }
    }

    public var reference: String {
        BibleCatalog.referenceString(
            bookId: bookId,
            chapter: chapter,
            verseStart: verseStart,
            verseEnd: verseEnd > verseStart ? verseEnd : nil
        )
    }

    public var shortReference: String {
        BibleCatalog.referenceString(
            bookId: bookId,
            chapter: chapter,
            verseStart: verseStart,
            verseEnd: verseEnd > verseStart ? verseEnd : nil,
            abbreviated: true
        )
    }

    public var masteryStatusLabel: String {
        switch masteryLevel {
        case 0..<30: return "Nuevo"
        case 30..<70: return "Aprendiendo"
        case 70..<95: return "Afianzando"
        default: return "Memorizado"
        }
    }
}

@Model
public final class VerseHighlight {
    public var id: UUID = UUID()
    public var bookId: Int = 1
    public var chapter: Int = 1
    public var verse: Int = 1
    public var versionId: String = "RV1909"
    public var colorName: String = "amber"
    public var note: String = ""
    public var updatedAt: Date = Date()

    public init(
        id: UUID = UUID(),
        bookId: Int,
        chapter: Int,
        verse: Int,
        versionId: String,
        colorName: String,
        note: String = "",
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.bookId = bookId
        self.chapter = chapter
        self.verse = verse
        self.versionId = versionId
        self.colorName = colorName
        self.note = note
        self.updatedAt = updatedAt
    }

    public var locationKey: String {
        "\(bookId)-\(chapter)-\(verse)"
    }
}
