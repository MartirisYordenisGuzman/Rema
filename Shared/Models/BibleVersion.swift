import Foundation

public struct BibleVersion: Identifiable, Hashable, Codable, Sendable {
    public let id: String           // API slug (e.g. "RV1960", "NVI", "NTV", "RV1909", "KJV")
    public let shortName: String    // Display badge (e.g. "RVR1960")
    public let fullName: String
    public let languageCode: String // "es", "en"
    public let languageName: String
    public let isBundledOffline: Bool
    public let description: String

    public init(
        id: String,
        shortName: String,
        fullName: String,
        languageCode: String,
        languageName: String,
        isBundledOffline: Bool = false,
        description: String = ""
    ) {
        self.id = id
        self.shortName = shortName
        self.fullName = fullName
        self.languageCode = languageCode
        self.languageName = languageName
        self.isBundledOffline = isBundledOffline
        self.description = description
    }

    public static let defaults: [BibleVersion] = [
        BibleVersion(
            id: "RV1909",
            shortName: "RV1909",
            fullName: "Reina-Valera 1909",
            languageCode: "es",
            languageName: "Español",
            isBundledOffline: true,
            description: "Dominio público · Capítulos clave offline + consulta online completa"
        ),
        BibleVersion(
            id: "RV1960",
            shortName: "RVR1960",
            fullName: "Reina-Valera 1960",
            languageCode: "es",
            languageName: "Español",
            isBundledOffline: false,
            description: "La traducción clásica en español · Descarga capítulos con caché offline"
        ),
        BibleVersion(
            id: "NVI",
            shortName: "NVI",
            fullName: "Nueva Versión Internacional",
            languageCode: "es",
            languageName: "Español",
            isBundledOffline: false,
            description: "Español contemporáneo claro y fluido · Caché automático al leer"
        ),
        BibleVersion(
            id: "NTV",
            shortName: "NTV",
            fullName: "Nueva Traducción Viviente",
            languageCode: "es",
            languageName: "Español",
            isBundledOffline: false,
            description: "Lenguaje natural y expresivo ideal para lectura diaria y devocional"
        ),
        BibleVersion(
            id: "LBLA",
            shortName: "LBLA",
            fullName: "La Biblia de las Américas",
            languageCode: "es",
            languageName: "Español",
            isBundledOffline: false,
            description: "Traducción literal fiel a los idiomas originales"
        ),
        BibleVersion(
            id: "DHH",
            shortName: "DHH",
            fullName: "Dios Habla Hoy",
            languageCode: "es",
            languageName: "Español",
            isBundledOffline: false,
            description: "Versión sencilla y accesible para todo lector"
        ),
        BibleVersion(
            id: "KJV",
            shortName: "KJV",
            fullName: "King James Version",
            languageCode: "en",
            languageName: "English",
            isBundledOffline: true,
            description: "Public domain · Key chapters offline + full online access"
        ),
        BibleVersion(
            id: "ESV",
            shortName: "ESV",
            fullName: "English Standard Version",
            languageCode: "en",
            languageName: "English",
            isBundledOffline: false,
            description: "Essentially literal English translation"
        ),
        BibleVersion(
            id: "NIV",
            shortName: "NIV",
            fullName: "New International Version",
            languageCode: "en",
            languageName: "English",
            isBundledOffline: false,
            description: "Clear modern English translation"
        )
    ]

    public static func find(_ id: String) -> BibleVersion {
        defaults.first { $0.id.caseInsensitiveCompare(id) == .orderedSame }
            ?? BibleVersion(
                id: id,
                shortName: id,
                fullName: id,
                languageCode: "es",
                languageName: "Español"
            )
    }
}

public struct BibleVerse: Identifiable, Hashable, Codable, Sendable {
    public let verse: Int
    public let text: String

    public var id: Int { verse }

    public init(verse: Int, text: String) {
        self.verse = verse
        self.text = text
    }
}

public struct BibleSearchResult: Identifiable, Hashable, Sendable {
    public let id: String
    public let versionId: String
    public let bookId: Int
    public let chapter: Int
    public let verse: Int
    public let text: String

    public var reference: String {
        BibleCatalog.referenceString(bookId: bookId, chapter: chapter, verseStart: verse)
    }
}
