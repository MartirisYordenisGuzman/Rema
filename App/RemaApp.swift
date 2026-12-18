import SwiftUI
import SwiftData

@main
struct RemaApp: App {
    private let modelContainer: ModelContainer
    @StateObject private var appState: AppState

    init() {
        let store = SharedStore.makeModelContainer()
        self.modelContainer = store.container
        _appState = StateObject(wrappedValue: AppState(isCloudKitActive: store.isCloudKitActive))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .modelContainer(modelContainer)
                .onOpenURL { url in
                    appState.handleDeepLink(url)
                }
                .task {
                    await seedInitialDataIfNeeded()
                }
        }
        #if os(macOS)
        .defaultSize(width: 1080, height: 740)
        #endif
    }

    @MainActor
    private func seedInitialDataIfNeeded() async {
        let context = modelContainer.mainContext
        let existingTags = (try? context.fetch(FetchDescriptor<VerseTag>())) ?? []
        var tagByName: [String: UUID] = Dictionary(uniqueKeysWithValues: existingTags.map { ($0.name, $0.id) })

        if existingTags.isEmpty {
            for (index, preset) in VerseTag.starterPresets.enumerated() {
                let tag = VerseTag(name: preset.name, icon: preset.icon, colorHex: preset.colorHex, sortOrder: index)
                context.insert(tag)
                tagByName[tag.name] = tag.id
            }
        }

        let existingVerses = (try? context.fetch(FetchDescriptor<MemorizedVerse>())) ?? []
        if existingVerses.isEmpty {
            for (idx, starter) in OfflineBibleData.starterMemorizedVerses.enumerated() {
                let ids = starter.tagNames.compactMap { tagByName[$0] }
                let verse = MemorizedVerse(
                    bookId: starter.bookId,
                    chapter: starter.chapter,
                    verseStart: starter.verseStart,
                    verseEnd: starter.verseEnd,
                    text: starter.text,
                    versionId: starter.versionId,
                    versionShortName: starter.versionId,
                    tagIDs: ids,
                    masteryLevel: idx == 0 ? 45 : (idx == 1 ? 60 : 20),
                    reviewCount: idx == 0 ? 3 : (idx == 1 ? 4 : 1),
                    isPinnedForWidget: idx == 0
                )
                context.insert(verse)
            }
        }

        try? context.save()
        SharedStore.syncSnapshot(from: context, preferences: appState.widgetPreferences)
    }
}
