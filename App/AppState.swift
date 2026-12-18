import SwiftUI
import SwiftData

public enum AppTab: String, CaseIterable, Identifiable {
    case today = "Hoy"
    case bible = "Biblia"
    case memorize = "Memorizar"
    case widgets = "Widgets"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .today: return "sun.max.fill"
        case .bible: return "book.fill"
        case .memorize: return "brain.head.profile"
        case .widgets: return "rectangle.grid.2x2.fill"
        }
    }
}

@MainActor
public final class AppState: ObservableObject {
    @Published public var selectedTab: AppTab = .today
    @Published public var activeBookId: Int = 19 { // Salmos
        didSet { UserDefaults.standard.set(activeBookId, forKey: "rema.reader.bookId") }
    }
    @Published public var activeChapter: Int = 23 {
        didSet { UserDefaults.standard.set(activeChapter, forKey: "rema.reader.chapter") }
    }
    @Published public var activeVersionId: String = "RV1909" {
        didSet { UserDefaults.standard.set(activeVersionId, forKey: "rema.reader.versionId") }
    }
    @Published public var scrollToVerse: Int? = nil

    // Reader appearance
    @Published public var readerTheme: ReaderThemeMode = .parchment {
        didSet { UserDefaults.standard.set(readerTheme.rawValue, forKey: "rema.reader.theme") }
    }
    @Published public var readerFont: ReaderFontChoice = .serif {
        didSet { UserDefaults.standard.set(readerFont.rawValue, forKey: "rema.reader.font") }
    }
    @Published public var readerFontSize: Double = 19 {
        didSet { UserDefaults.standard.set(readerFontSize, forKey: "rema.reader.fontSize") }
    }
    @Published public var readerLineSpacing: Double = 7 {
        didSet { UserDefaults.standard.set(readerLineSpacing, forKey: "rema.reader.lineSpacing") }
    }

    // Navigation triggers from widgets or cards
    @Published public var practiceTargetVerseID: UUID? = nil
    @Published public var filterTagIDInLibrary: UUID? = nil
    @Published public var showSettingsSheet: Bool = false

    // Widget studio preferences synced with App Group
    @Published public var widgetPreferences: WidgetPreferences

    public let isCloudKitActive: Bool

    public init(isCloudKitActive: Bool = false) {
        self.isCloudKitActive = isCloudKitActive
        let defaults = UserDefaults.standard

        let savedBook = defaults.integer(forKey: "rema.reader.bookId")
        if savedBook > 0 { self.activeBookId = savedBook }

        let savedChapter = defaults.integer(forKey: "rema.reader.chapter")
        if savedChapter > 0 { self.activeChapter = savedChapter }

        if let savedVersion = defaults.string(forKey: "rema.reader.versionId"), !savedVersion.isEmpty {
            self.activeVersionId = savedVersion
        }
        if let savedTheme = defaults.string(forKey: "rema.reader.theme"),
           let mode = ReaderThemeMode(rawValue: savedTheme) {
            self.readerTheme = mode
        }
        if let savedFont = defaults.string(forKey: "rema.reader.font"),
           let choice = ReaderFontChoice(rawValue: savedFont) {
            self.readerFont = choice
        }
        let savedSize = defaults.double(forKey: "rema.reader.fontSize")
        if savedSize >= 13 && savedSize <= 32 {
            self.readerFontSize = savedSize
        }
        let savedSpacing = defaults.double(forKey: "rema.reader.lineSpacing")
        if savedSpacing >= 2 && savedSpacing <= 18 {
            self.readerLineSpacing = savedSpacing
        }

        self.widgetPreferences = SharedStore.loadWidgetSnapshot().preferences
    }

    public func openInReader(bookId: Int, chapter: Int, verse: Int? = nil, versionId: String? = nil) {
        if let versionId { activeVersionId = versionId }
        activeBookId = bookId
        activeChapter = chapter
        scrollToVerse = verse
        selectedTab = .bible
    }

    public func openTagInLibrary(_ tagID: UUID?) {
        filterTagIDInLibrary = tagID
        selectedTab = .memorize
    }

    public func handleDeepLink(_ url: URL) {
        guard url.scheme == "rema" else { return }
        let host = url.host ?? ""
        let parts = url.pathComponents.filter { $0 != "/" }

        switch host {
        case "practice":
            if let first = parts.first, let id = UUID(uuidString: first) {
                selectedTab = .memorize
                practiceTargetVerseID = id
            }
        case "read":
            if parts.count >= 2,
               let book = Int(parts[0]),
               let chapter = Int(parts[1]) {
                let verse = parts.count >= 3 ? Int(parts[2]) : nil
                openInReader(bookId: book, chapter: chapter, verse: verse)
            }
        case "widgets":
            selectedTab = .widgets
        default:
            selectedTab = .today
        }
    }
}
