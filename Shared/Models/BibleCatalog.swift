import Foundation

public enum Testament: String, Codable, CaseIterable, Identifiable, Sendable {
    case old = "AT"
    case new = "NT"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .old: return "Antiguo Testamento"
        case .new: return "Nuevo Testamento"
        }
    }

    public var shortName: String {
        switch self {
        case .old: return "Antiguo"
        case .new: return "Nuevo"
        }
    }
}

public struct BibleBook: Identifiable, Hashable, Codable, Sendable {
    public let id: Int            // 1...66 standard Protestant canon (matches Bolls.life)
    public let nameES: String
    public let nameEN: String
    public let abbrevES: String
    public let chapters: Int
    public let testament: Testament

    public func displayName(for languageCode: String) -> String {
        languageCode.lowercased().hasPrefix("en") ? nameEN : nameES
    }
}

public enum BibleCatalog {
    public static let books: [BibleBook] = [
        // Antiguo Testamento (1-39)
        BibleBook(id: 1, nameES: "Génesis", nameEN: "Genesis", abbrevES: "Gén", chapters: 50, testament: .old),
        BibleBook(id: 2, nameES: "Éxodo", nameEN: "Exodus", abbrevES: "Éx", chapters: 40, testament: .old),
        BibleBook(id: 3, nameES: "Levítico", nameEN: "Leviticus", abbrevES: "Lev", chapters: 27, testament: .old),
        BibleBook(id: 4, nameES: "Números", nameEN: "Numbers", abbrevES: "Núm", chapters: 36, testament: .old),
        BibleBook(id: 5, nameES: "Deuteronomio", nameEN: "Deuteronomy", abbrevES: "Deut", chapters: 34, testament: .old),
        BibleBook(id: 6, nameES: "Josué", nameEN: "Joshua", abbrevES: "Jos", chapters: 24, testament: .old),
        BibleBook(id: 7, nameES: "Jueces", nameEN: "Judges", abbrevES: "Jue", chapters: 21, testament: .old),
        BibleBook(id: 8, nameES: "Rut", nameEN: "Ruth", abbrevES: "Rut", chapters: 4, testament: .old),
        BibleBook(id: 9, nameES: "1 Samuel", nameEN: "1 Samuel", abbrevES: "1 Sam", chapters: 31, testament: .old),
        BibleBook(id: 10, nameES: "2 Samuel", nameEN: "2 Samuel", abbrevES: "2 Sam", chapters: 24, testament: .old),
        BibleBook(id: 11, nameES: "1 Reyes", nameEN: "1 Kings", abbrevES: "1 Rey", chapters: 22, testament: .old),
        BibleBook(id: 12, nameES: "2 Reyes", nameEN: "2 Kings", abbrevES: "2 Rey", chapters: 25, testament: .old),
        BibleBook(id: 13, nameES: "1 Crónicas", nameEN: "1 Chronicles", abbrevES: "1 Cró", chapters: 29, testament: .old),
        BibleBook(id: 14, nameES: "2 Crónicas", nameEN: "2 Chronicles", abbrevES: "2 Cró", chapters: 36, testament: .old),
        BibleBook(id: 15, nameES: "Esdras", nameEN: "Ezra", abbrevES: "Esd", chapters: 10, testament: .old),
        BibleBook(id: 16, nameES: "Nehemías", nameEN: "Nehemiah", abbrevES: "Neh", chapters: 13, testament: .old),
        BibleBook(id: 17, nameES: "Ester", nameEN: "Esther", abbrevES: "Est", chapters: 10, testament: .old),
        BibleBook(id: 18, nameES: "Job", nameEN: "Job", abbrevES: "Job", chapters: 42, testament: .old),
        BibleBook(id: 19, nameES: "Salmos", nameEN: "Psalms", abbrevES: "Sal", chapters: 150, testament: .old),
        BibleBook(id: 20, nameES: "Proverbios", nameEN: "Proverbs", abbrevES: "Prov", chapters: 31, testament: .old),
        BibleBook(id: 21, nameES: "Eclesiastés", nameEN: "Ecclesiastes", abbrevES: "Ecl", chapters: 12, testament: .old),
        BibleBook(id: 22, nameES: "Cantares", nameEN: "Song of Solomon", abbrevES: "Cant", chapters: 8, testament: .old),
        BibleBook(id: 23, nameES: "Isaías", nameEN: "Isaiah", abbrevES: "Isa", chapters: 66, testament: .old),
        BibleBook(id: 24, nameES: "Jeremías", nameEN: "Jeremiah", abbrevES: "Jer", chapters: 52, testament: .old),
        BibleBook(id: 25, nameES: "Lamentaciones", nameEN: "Lamentations", abbrevES: "Lam", chapters: 5, testament: .old),
        BibleBook(id: 26, nameES: "Ezequiel", nameEN: "Ezekiel", abbrevES: "Eze", chapters: 48, testament: .old),
        BibleBook(id: 27, nameES: "Daniel", nameEN: "Daniel", abbrevES: "Dan", chapters: 12, testament: .old),
        BibleBook(id: 28, nameES: "Oseas", nameEN: "Hosea", abbrevES: "Ose", chapters: 14, testament: .old),
        BibleBook(id: 29, nameES: "Joel", nameEN: "Joel", abbrevES: "Joel", chapters: 3, testament: .old),
        BibleBook(id: 30, nameES: "Amós", nameEN: "Amos", abbrevES: "Amós", chapters: 9, testament: .old),
        BibleBook(id: 31, nameES: "Abdías", nameEN: "Obadiah", abbrevES: "Abd", chapters: 1, testament: .old),
        BibleBook(id: 32, nameES: "Jonás", nameEN: "Jonah", abbrevES: "Jon", chapters: 4, testament: .old),
        BibleBook(id: 33, nameES: "Miqueas", nameEN: "Micah", abbrevES: "Miq", chapters: 7, testament: .old),
        BibleBook(id: 34, nameES: "Nahúm", nameEN: "Nahum", abbrevES: "Nah", chapters: 3, testament: .old),
        BibleBook(id: 35, nameES: "Habacuc", nameEN: "Habakkuk", abbrevES: "Hab", chapters: 3, testament: .old),
        BibleBook(id: 36, nameES: "Sofonías", nameEN: "Zephaniah", abbrevES: "Sof", chapters: 3, testament: .old),
        BibleBook(id: 37, nameES: "Hageo", nameEN: "Haggai", abbrevES: "Hag", chapters: 2, testament: .old),
        BibleBook(id: 38, nameES: "Zacarías", nameEN: "Zechariah", abbrevES: "Zac", chapters: 14, testament: .old),
        BibleBook(id: 39, nameES: "Malaquías", nameEN: "Malachi", abbrevES: "Mal", chapters: 4, testament: .old),

        // Nuevo Testamento (40-66)
        BibleBook(id: 40, nameES: "Mateo", nameEN: "Matthew", abbrevES: "Mat", chapters: 28, testament: .new),
        BibleBook(id: 41, nameES: "Marcos", nameEN: "Mark", abbrevES: "Mar", chapters: 16, testament: .new),
        BibleBook(id: 42, nameES: "Lucas", nameEN: "Luke", abbrevES: "Luc", chapters: 24, testament: .new),
        BibleBook(id: 43, nameES: "Juan", nameEN: "John", abbrevES: "Jn", chapters: 21, testament: .new),
        BibleBook(id: 44, nameES: "Hechos", nameEN: "Acts", abbrevES: "Hch", chapters: 28, testament: .new),
        BibleBook(id: 45, nameES: "Romanos", nameEN: "Romans", abbrevES: "Rom", chapters: 16, testament: .new),
        BibleBook(id: 46, nameES: "1 Corintios", nameEN: "1 Corinthians", abbrevES: "1 Cor", chapters: 16, testament: .new),
        BibleBook(id: 47, nameES: "2 Corintios", nameEN: "2 Corinthians", abbrevES: "2 Cor", chapters: 13, testament: .new),
        BibleBook(id: 48, nameES: "Gálatas", nameEN: "Galatians", abbrevES: "Gál", chapters: 6, testament: .new),
        BibleBook(id: 49, nameES: "Efesios", nameEN: "Ephesians", abbrevES: "Ef", chapters: 6, testament: .new),
        BibleBook(id: 50, nameES: "Filipenses", nameEN: "Philippians", abbrevES: "Fil", chapters: 4, testament: .new),
        BibleBook(id: 51, nameES: "Colosenses", nameEN: "Colossians", abbrevES: "Col", chapters: 4, testament: .new),
        BibleBook(id: 52, nameES: "1 Tesalonicenses", nameEN: "1 Thessalonians", abbrevES: "1 Tes", chapters: 5, testament: .new),
        BibleBook(id: 53, nameES: "2 Tesalonicenses", nameEN: "2 Thessalonians", abbrevES: "2 Tes", chapters: 3, testament: .new),
        BibleBook(id: 54, nameES: "1 Timoteo", nameEN: "1 Timothy", abbrevES: "1 Tim", chapters: 6, testament: .new),
        BibleBook(id: 55, nameES: "2 Timoteo", nameEN: "2 Timothy", abbrevES: "2 Tim", chapters: 4, testament: .new),
        BibleBook(id: 56, nameES: "Tito", nameEN: "Titus", abbrevES: "Tit", chapters: 3, testament: .new),
        BibleBook(id: 57, nameES: "Filemón", nameEN: "Philemon", abbrevES: "Flm", chapters: 1, testament: .new),
        BibleBook(id: 58, nameES: "Hebreos", nameEN: "Hebrews", abbrevES: "Heb", chapters: 13, testament: .new),
        BibleBook(id: 59, nameES: "Santiago", nameEN: "James", abbrevES: "Stg", chapters: 5, testament: .new),
        BibleBook(id: 60, nameES: "1 Pedro", nameEN: "1 Peter", abbrevES: "1 Ped", chapters: 5, testament: .new),
        BibleBook(id: 61, nameES: "2 Pedro", nameEN: "2 Peter", abbrevES: "2 Ped", chapters: 3, testament: .new),
        BibleBook(id: 62, nameES: "1 Juan", nameEN: "1 John", abbrevES: "1 Jn", chapters: 5, testament: .new),
        BibleBook(id: 63, nameES: "2 Juan", nameEN: "2 John", abbrevES: "2 Jn", chapters: 1, testament: .new),
        BibleBook(id: 64, nameES: "3 Juan", nameEN: "3 John", abbrevES: "3 Jn", chapters: 1, testament: .new),
        BibleBook(id: 65, nameES: "Judas", nameEN: "Jude", abbrevES: "Jud", chapters: 1, testament: .new),
        BibleBook(id: 66, nameES: "Apocalipsis", nameEN: "Revelation", abbrevES: "Apoc", chapters: 22, testament: .new)
    ]

    public static func book(id: Int) -> BibleBook? {
        books.first { $0.id == id }
    }

    public static func referenceString(
        bookId: Int,
        chapter: Int,
        verseStart: Int,
        verseEnd: Int? = nil,
        languageCode: String = "es",
        abbreviated: Bool = false
    ) -> String {
        guard let book = book(id: bookId) else {
            return "\(chapter):\(verseStart)"
        }
        let name = abbreviated ? book.abbrevES : book.displayName(for: languageCode)
        if let end = verseEnd, end > verseStart {
            return "\(name) \(chapter):\(verseStart)-\(end)"
        }
        return "\(name) \(chapter):\(verseStart)"
    }
}
