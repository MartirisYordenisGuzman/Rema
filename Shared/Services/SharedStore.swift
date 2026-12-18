import Foundation
import SwiftData
import WidgetKit

public enum RemaStorageConfig {
    /// Update this identifier to match your Apple Developer Team's App Group
    /// in Signing & Capabilities for both `Rema` and `RemaWidgets`.
    public static let appGroupIdentifier = "group.com.rema.bible"
    public static let iCloudContainerIdentifier = "iCloud.com.rema.bible"
    public static let iCloudSyncEnabledKey = "rema.icloud.sync.enabled"
    public static let streakCountKey = "rema.streak.count"
    public static let lastPracticeDayKey = "rema.streak.lastDay"
    public static let snapshotFileName = "widget_snapshot.json"

    public static var sharedContainerURL: URL {
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) {
            return groupURL
        }
        // Safe fallback when running unsigned locally without App Group provisioning
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let fallback = appSupport.appendingPathComponent("RemaShared", isDirectory: true)
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }

    public static var snapshotURL: URL {
        sharedContainerURL.appendingPathComponent(snapshotFileName)
    }

    public static var bibleCacheDirectory: URL {
        let dir = sharedContainerURL.appendingPathComponent("BibleCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
}

public enum SharedStore {
    public static let schema = Schema([
        MemorizedVerse.self,
        VerseTag.self,
        VerseHighlight.self
    ])

    public static func makeModelContainer() -> (container: ModelContainer, isCloudKitActive: Bool) {
        let wantsCloudKit = UserDefaults.standard.bool(forKey: RemaStorageConfig.iCloudSyncEnabledKey)
        let storeURL = RemaStorageConfig.sharedContainerURL.appendingPathComponent("Rema.store")

        if wantsCloudKit {
            do {
                let cloudConfig = ModelConfiguration(
                    "RemaCloud",
                    schema: schema,
                    url: storeURL,
                    cloudKitDatabase: .private(RemaStorageConfig.iCloudContainerIdentifier)
                )
                let container = try ModelContainer(for: schema, configurations: [cloudConfig])
                return (container, true)
            } catch {
                // Gracefully fall back to local store when iCloud entitlement/account is unavailable
                print("[Rema] CloudKit unavailable (\(error.localizedDescription)); using local SwiftData store.")
            }
        }

        do {
            let localConfig = ModelConfiguration(
                "RemaLocal",
                schema: schema,
                url: storeURL,
                cloudKitDatabase: .none
            )
            let container = try ModelContainer(for: schema, configurations: [localConfig])
            return (container, false)
        } catch {
            // Last-resort in-memory fallback so the app never crashes on launch
            let memConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            let container = try! ModelContainer(for: schema, configurations: [memConfig])
            return (container, false)
        }
    }

    // MARK: - App Group Widget Snapshot Sync

    public static func loadWidgetSnapshot() -> WidgetLibrarySnapshot {
        let url = RemaStorageConfig.snapshotURL
        guard let data = try? Data(contentsOf: url) else {
            return .sample
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(WidgetLibrarySnapshot.self, from: data)) ?? .sample
    }

    public static func saveWidgetSnapshot(_ snapshot: WidgetLibrarySnapshot, reloadTimelines: Bool = true) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return }
        try? data.write(to: RemaStorageConfig.snapshotURL, options: [.atomic])
        if reloadTimelines {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    @MainActor
    public static func syncSnapshot(from context: ModelContext, preferences: WidgetPreferences? = nil) {
        let existing = loadWidgetSnapshot()
        let activePrefs = preferences ?? existing.preferences

        let tags = (try? context.fetch(FetchDescriptor<VerseTag>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        let verses = (try? context.fetch(FetchDescriptor<MemorizedVerse>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))) ?? []

        // Apply any reviews recorded interactively from a Widget while the app was closed
        if !existing.pendingReviewedVerseIDs.isEmpty {
            let pendingSet = Set(existing.pendingReviewedVerseIDs)
            var didMutate = false
            for verse in verses where pendingSet.contains(verse.id) {
                verse.reviewCount += 1
                verse.masteryLevel = min(100, verse.masteryLevel + 8)
                verse.lastReviewedAt = Date()
                verse.nextReviewAt = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                didMutate = true
            }
            if didMutate {
                try? context.save()
                MemorizationEngine.recordPracticeActivity()
            }
        }

        let tagMap = Dictionary(uniqueKeysWithValues: tags.map { ($0.id, $0) })

        let tagSnapshots = tags.map {
            WidgetTagSnapshot(id: $0.id, name: $0.name, icon: $0.icon, colorHex: $0.colorHex)
        }

        let verseSnapshots = verses.map { v in
            let names = v.tagIDs.compactMap { tagMap[$0]?.name }
            return WidgetVerseSnapshot(
                id: v.id,
                reference: v.reference,
                shortReference: v.shortReference,
                text: v.text,
                versionShortName: v.versionShortName,
                tagIDs: v.tagIDs,
                tagNames: names,
                masteryLevel: v.masteryLevel,
                reviewCount: v.reviewCount,
                isPinned: v.isPinnedForWidget,
                bookId: v.bookId,
                chapter: v.chapter,
                verseStart: v.verseStart
            )
        }

        let updated = WidgetLibrarySnapshot(
            verses: verseSnapshots,
            tags: tagSnapshots,
            preferences: activePrefs,
            manualIndex: existing.manualIndex,
            pendingReviewedVerseIDs: [],
            updatedAt: Date()
        )
        saveWidgetSnapshot(updated, reloadTimelines: true)
    }

    public static func advanceManualWidgetIndex(forTagID tagID: UUID?) {
        var snapshot = loadWidgetSnapshot()
        let pool = snapshot.filteredVerses(forTagID: tagID)
        guard !pool.isEmpty else { return }
        snapshot.manualIndex = (snapshot.manualIndex + 1) % max(pool.count, 1)
        snapshot.updatedAt = Date()
        saveWidgetSnapshot(snapshot, reloadTimelines: true)
    }

    public static func markVerseReviewedFromWidget(verseID: UUID) {
        var snapshot = loadWidgetSnapshot()
        if let idx = snapshot.verses.firstIndex(where: { $0.id == verseID }) {
            let old = snapshot.verses[idx]
            snapshot.verses[idx] = WidgetVerseSnapshot(
                id: old.id,
                reference: old.reference,
                shortReference: old.shortReference,
                text: old.text,
                versionShortName: old.versionShortName,
                tagIDs: old.tagIDs,
                tagNames: old.tagNames,
                masteryLevel: min(100, old.masteryLevel + 8),
                reviewCount: old.reviewCount + 1,
                isPinned: old.isPinned,
                bookId: old.bookId,
                chapter: old.chapter,
                verseStart: old.verseStart
            )
        }
        if !snapshot.pendingReviewedVerseIDs.contains(verseID) {
            snapshot.pendingReviewedVerseIDs.append(verseID)
        }
        snapshot.updatedAt = Date()
        saveWidgetSnapshot(snapshot, reloadTimelines: true)
    }
}
