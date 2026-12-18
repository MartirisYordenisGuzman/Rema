import Foundation
import WidgetKit

struct RemaWidgetEntry: TimelineEntry {
    let date: Date
    let verse: WidgetVerseSnapshot
    let theme: WidgetVisualTheme
    let typography: WidgetTypographyStyle
    let showVersionBadge: Bool
    let showTagBadge: Bool
    let showMasteryBar: Bool
    let fontScale: Double
    let activeTagID: UUID?
    let totalInPool: Int
}

struct RemaTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> RemaWidgetEntry {
        makeEntry(
            date: Date(),
            verse: WidgetLibrarySnapshot.sample.verses[0],
            preferences: WidgetPreferences(),
            configuration: RemaWidgetConfigurationIntent(),
            activeTagID: nil,
            poolCount: 2
        )
    }

    func snapshot(for configuration: RemaWidgetConfigurationIntent, in context: Context) async -> RemaWidgetEntry {
        let snapshot = SharedStore.loadWidgetSnapshot()
        let tagID = resolvedTagID(configuration: configuration, preferences: snapshot.preferences)
        let pool = snapshot.filteredVerses(forTagID: tagID)
        let verse = pool.first ?? WidgetLibrarySnapshot.sample.verses[0]
        return makeEntry(
            date: Date(),
            verse: verse,
            preferences: snapshot.preferences,
            configuration: configuration,
            activeTagID: tagID,
            poolCount: max(pool.count, 1)
        )
    }

    func timeline(for configuration: RemaWidgetConfigurationIntent, in context: Context) async -> Timeline<RemaWidgetEntry> {
        let snapshot = SharedStore.loadWidgetSnapshot()
        let prefs = snapshot.preferences
        let tagID = resolvedTagID(configuration: configuration, preferences: prefs)
        let pool = snapshot.filteredVerses(forTagID: tagID)
        let verses = pool.isEmpty ? WidgetLibrarySnapshot.sample.verses : pool

        let rotation = configuration.rotation.resolved(fallback: prefs.rotationInterval)
        let now = Date()

        // Manual mode: stick to manualIndex until the user taps "Next" on the widget
        guard let stepSeconds = rotation.intervalSeconds, verses.count > 1 else {
            let selected = verses[snapshot.manualIndex % verses.count]
            let entry = makeEntry(
                date: now,
                verse: selected,
                preferences: prefs,
                configuration: configuration,
                activeTagID: tagID,
                poolCount: verses.count
            )
            return Timeline(entries: [entry], policy: .never)
        }

        // Automatic rotation: generate up to 12 future timeline entries spaced by rotation interval
        var entries: [RemaWidgetEntry] = []
        let baseSlot = Int(now.timeIntervalSinceReferenceDate / stepSeconds) + snapshot.manualIndex

        for offset in 0..<12 {
            let entryDate = now.addingTimeInterval(Double(offset) * stepSeconds)
            let idx = abs(baseSlot + offset) % verses.count
            let entry = makeEntry(
                date: entryDate,
                verse: verses[idx],
                preferences: prefs,
                configuration: configuration,
                activeTagID: tagID,
                poolCount: verses.count
            )
            entries.append(entry)
        }

        return Timeline(entries: entries, policy: .atEnd)
    }

    private func resolvedTagID(
        configuration: RemaWidgetConfigurationIntent,
        preferences: WidgetPreferences
    ) -> UUID? {
        if let chosenTag = configuration.tag {
            return chosenTag.tagUUID
        }
        return preferences.activeTagID
    }

    private func makeEntry(
        date: Date,
        verse: WidgetVerseSnapshot,
        preferences: WidgetPreferences,
        configuration: RemaWidgetConfigurationIntent,
        activeTagID: UUID?,
        poolCount: Int
    ) -> RemaWidgetEntry {
        RemaWidgetEntry(
            date: date,
            verse: verse,
            theme: configuration.theme.resolved(fallback: preferences.defaultTheme),
            typography: configuration.typography.resolved(fallback: preferences.defaultTypography),
            showVersionBadge: preferences.showVersionBadge,
            showTagBadge: preferences.showTagBadge,
            showMasteryBar: preferences.showMasteryBar,
            fontScale: preferences.fontScale,
            activeTagID: activeTagID,
            totalInPool: poolCount
        )
    }
}
