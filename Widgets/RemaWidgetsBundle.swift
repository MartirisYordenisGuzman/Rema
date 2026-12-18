import WidgetKit
import SwiftUI

struct RemaVerseWidget: Widget {
    let kind: String = "RemaVerseWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: RemaWidgetConfigurationIntent.self,
            provider: RemaTimelineProvider()
        ) { entry in
            RemaWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Versículo Rema")
        .description("Muestra y rota tus versículos bíblicos por temática en tu pantalla de inicio, escritorio o pantalla de bloqueo.")
        .supportedFamilies(supportedFamilies)
    }

    private var supportedFamilies: [WidgetFamily] {
        #if os(iOS)
        return [
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryRectangular,
            .accessoryInline,
            .accessoryCircular
        ]
        #else
        return [
            .systemSmall,
            .systemMedium,
            .systemLarge
        ]
        #endif
    }
}

@main
struct RemaWidgetsBundle: WidgetBundle {
    var body: some Widget {
        RemaVerseWidget()
    }
}
