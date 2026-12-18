import Foundation
import AppIntents
import WidgetKit

// MARK: - Dynamic Tag / Theme Entity for Widget Configuration

struct WidgetTagOption: AppEntity, Hashable {
    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Temática")
    }

    static var defaultQuery = WidgetTagQuery()

    let id: String        // "all" or UUID string
    let name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }

    var tagUUID: UUID? {
        id == "all" ? nil : UUID(uuidString: id)
    }

    static let allOption = WidgetTagOption(id: "all", name: "Todas las temáticas")
}

struct WidgetTagQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [WidgetTagOption] {
        let all = availableOptions()
        return identifiers.compactMap { id in
            all.first(where: { $0.id == id })
        }
    }

    func suggestedEntities() async throws -> [WidgetTagOption] {
        availableOptions()
    }

    func defaultResult() async -> WidgetTagOption? {
        .allOption
    }

    private func availableOptions() -> [WidgetTagOption] {
        let snapshot = SharedStore.loadWidgetSnapshot()
        var list = [WidgetTagOption.allOption]
        list.append(contentsOf: snapshot.tags.map {
            WidgetTagOption(id: $0.id.uuidString, name: $0.name)
        })
        return list
    }
}

// MARK: - Widget Style Enums

enum WidgetThemeAppEnum: String, AppEnum {
    case appDefault
    case parchment
    case midnight
    case olive
    case terracotta
    case minimal
    case ocean

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Tema visual")
    }

    static var caseDisplayRepresentations: [WidgetThemeAppEnum: DisplayRepresentation] {
        [
            .appDefault: "Según la app",
            .parchment: "Pergamino",
            .midnight: "Noche Serena",
            .olive: "Olivo",
            .terracotta: "Terracota",
            .minimal: "Minimalista",
            .ocean: "Océano"
        ]
    }

    func resolved(fallback: WidgetVisualTheme) -> WidgetVisualTheme {
        switch self {
        case .appDefault: return fallback
        case .parchment: return .parchment
        case .midnight: return .midnight
        case .olive: return .olive
        case .terracotta: return .terracotta
        case .minimal: return .minimal
        case .ocean: return .ocean
        }
    }
}

enum WidgetTypographyAppEnum: String, AppEnum {
    case appDefault
    case serif
    case modern
    case rounded

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Tipografía")
    }

    static var caseDisplayRepresentations: [WidgetTypographyAppEnum: DisplayRepresentation] {
        [
            .appDefault: "Según la app",
            .serif: "Editorial Serif",
            .modern: "Moderna",
            .rounded: "Suave"
        ]
    }

    func resolved(fallback: WidgetTypographyStyle) -> WidgetTypographyStyle {
        switch self {
        case .appDefault: return fallback
        case .serif: return .serif
        case .modern: return .modern
        case .rounded: return .rounded
        }
    }
}

enum WidgetRotationAppEnum: String, AppEnum {
    case appDefault
    case everyHour
    case everyThreeHours
    case everySixHours
    case daily
    case manual

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Rotación")
    }

    static var caseDisplayRepresentations: [WidgetRotationAppEnum: DisplayRepresentation] {
        [
            .appDefault: "Según la app",
            .everyHour: "Cada hora",
            .everyThreeHours: "Cada 3 horas",
            .everySixHours: "Cada 6 horas",
            .daily: "Cada día",
            .manual: "Manual"
        ]
    }

    func resolved(fallback: WidgetRotationInterval) -> WidgetRotationInterval {
        switch self {
        case .appDefault: return fallback
        case .everyHour: return .everyHour
        case .everyThreeHours: return .everyThreeHours
        case .everySixHours: return .everySixHours
        case .daily: return .daily
        case .manual: return .manual
        }
    }
}

// MARK: - Widget Configuration Intent

struct RemaWidgetConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Configurar Widget de Rema"
    static var description = IntentDescription("Elige la temática, el estilo visual y cada cuánto rotar tus versículos.")

    @Parameter(title: "Temática / Etiqueta")
    var tag: WidgetTagOption?

    @Parameter(title: "Tema visual", default: .appDefault)
    var theme: WidgetThemeAppEnum

    @Parameter(title: "Tipografía", default: .appDefault)
    var typography: WidgetTypographyAppEnum

    @Parameter(title: "Rotación", default: .appDefault)
    var rotation: WidgetRotationAppEnum
}

// MARK: - Interactive Widget Intents (iOS 17+ / macOS 14+)

struct NextVerseWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "Siguiente versículo"
    static var description = IntentDescription("Cambia al siguiente versículo de tu lista de memorización.")

    @Parameter(title: "ID de etiqueta")
    var tagIDString: String?

    init() {
        self.tagIDString = nil
    }

    init(tagID: UUID?) {
        self.tagIDString = tagID?.uuidString
    }

    func perform() async throws -> some IntentResult {
        let tagID = tagIDString.flatMap { UUID(uuidString: $0) }
        SharedStore.advanceManualWidgetIndex(forTagID: tagID)
        return .result()
    }
}

struct MarkReviewedWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "Marcar como repasado"
    static var description = IntentDescription("Registra un repaso de memorización para este versículo.")

    @Parameter(title: "ID de versículo")
    var verseIDString: String

    init() {
        self.verseIDString = ""
    }

    init(verseID: UUID) {
        self.verseIDString = verseID.uuidString
    }

    func perform() async throws -> some IntentResult {
        if let uuid = UUID(uuidString: verseIDString) {
            SharedStore.markVerseReviewedFromWidget(verseID: uuid)
        }
        return .result()
    }
}
