import Foundation

public enum BibleLoadSource: String, Sendable {
    case memoryCache = "Memoria"
    case diskCache = "Guardado offline"
    case offlineBundle = "Offline incluido"
    case onlineAPI = "En línea"
}

public struct LoadedChapter: Sendable {
    public let verses: [BibleVerse]
    public let source: BibleLoadSource
    public let versionId: String
}

@MainActor
public final class BibleService: ObservableObject {
    public static let shared = BibleService()

    @Published public var availableVersions: [BibleVersion] = BibleVersion.defaults
    @Published public var isRefreshingCatalog = false
    @Published public var cachedChapterCount: Int = 0

    private var memoryCache: [String: [BibleVerse]] = [:]
    private let session: URLSession

    public init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 20
        self.session = URLSession(configuration: config)
        self.cachedChapterCount = Self.countCachedChaptersOnDisk()
    }

    // MARK: - Chapter Loading (Hybrid: Memory -> Disk -> Live Bolls.life -> Offline Bundle)

    public func loadChapter(
        versionId: String,
        bookId: Int,
        chapter: Int,
        forceRefresh: Bool = false
    ) async throws -> LoadedChapter {
        let normalizedVersion = versionId.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = "\(normalizedVersion)-\(bookId)-\(chapter)"

        if !forceRefresh, let cached = memoryCache[key], !cached.isEmpty {
            return LoadedChapter(verses: cached, source: .memoryCache, versionId: normalizedVersion)
        }

        if !forceRefresh, let diskVerses = loadFromDisk(versionId: normalizedVersion, bookId: bookId, chapter: chapter), !diskVerses.isEmpty {
            memoryCache[key] = diskVerses
            return LoadedChapter(verses: diskVerses, source: .diskCache, versionId: normalizedVersion)
        }

        // Try live Bolls.life API first for full 66-book coverage
        do {
            let apiVerses = try await fetchFromBollsAPI(versionId: normalizedVersion, bookId: bookId, chapter: chapter)
            if !apiVerses.isEmpty {
                memoryCache[key] = apiVerses
                saveToDisk(verses: apiVerses, versionId: normalizedVersion, bookId: bookId, chapter: chapter)
                cachedChapterCount = Self.countCachedChaptersOnDisk()
                return LoadedChapter(verses: apiVerses, source: .onlineAPI, versionId: normalizedVersion)
            }
        } catch {
            // Fall through to offline bundle if offline or API unavailable
        }

        // Fallback 1: exact version in bundled offline pack
        if let bundled = OfflineBibleData.chapter(versionId: normalizedVersion, bookId: bookId, chapter: chapter) {
            memoryCache[key] = bundled
            return LoadedChapter(verses: bundled, source: .offlineBundle, versionId: normalizedVersion)
        }

        // Fallback 2: matching language public-domain offline pack (RV1909 / KJV)
        let lang = BibleVersion.find(normalizedVersion).languageCode
        let fallbackVersion = lang == "en" ? "KJV" : "RV1909"
        if let bundled = OfflineBibleData.chapter(versionId: fallbackVersion, bookId: bookId, chapter: chapter) {
            return LoadedChapter(verses: bundled, source: .offlineBundle, versionId: fallbackVersion)
        }

        throw BibleServiceError.chapterUnavailableOffline
    }

    // MARK: - Search (Live API + Offline Fallback)

    public func search(query: String, versionId: String) async -> [BibleSearchResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        if let online = try? await searchBollsAPI(query: trimmed, versionId: versionId), !online.isEmpty {
            return online
        }
        return OfflineBibleData.searchOffline(query: trimmed, versionId: versionId)
    }

    // MARK: - Dynamic Version Catalog Refresh

    public func refreshAvailableVersions() async {
        guard !isRefreshingCatalog else { return }
        isRefreshingCatalog = true
        defer { isRefreshingCatalog = false }

        guard let url = URL(string: "https://bolls.life/static/bolls/app/views/languages.json") else { return }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return }
            let groups = try JSONDecoder().decode([BollsLanguageGroup].self, from: data)

            var merged = BibleVersion.defaults
            var seen = Set(merged.map { $0.id.uppercased() })

            for group in groups {
                let langLower = group.language.lowercased()
                let isSpanish = langLower.contains("spanish") || langLower.contains("español")
                let isEnglish = langLower.contains("english")
                guard isSpanish || isEnglish else { continue }

                for t in group.translations {
                    let upper = t.short_name.uppercased()
                    if !seen.contains(upper) {
                        seen.insert(upper)
                        merged.append(BibleVersion(
                            id: t.short_name,
                            shortName: t.short_name,
                            fullName: t.full_name,
                            languageCode: isSpanish ? "es" : "en",
                            languageName: isSpanish ? "Español" : "English",
                            isBundledOffline: false,
                            description: "Disponible en línea · Caché automático al leer"
                        ))
                    }
                }
            }
            availableVersions = merged
        } catch {
            // Keep default curated catalog silently when offline
        }
    }

    // MARK: - Cache Maintenance

    public func clearDiskCache() {
        let dir = RemaStorageConfig.bibleCacheDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for file in files {
                try? FileManager.default.removeItem(at: file)
            }
        }
        memoryCache.removeAll()
        cachedChapterCount = 0
    }

    // MARK: - Bolls.life Networking

    private func fetchFromBollsAPI(versionId: String, bookId: Int, chapter: Int) async throws -> [BibleVerse] {
        // Bolls uses "RV1960" or "RVR1960" depending on catalog; try requested slug then fallback alias
        let candidates = slugCandidates(for: versionId)
        for slug in candidates {
            guard let encoded = slug.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
                  let url = URL(string: "https://bolls.life/get-text/\(encoded)/\(bookId)/\(chapter)/") else {
                continue
            }
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                continue
            }
            let rawVerses = try JSONDecoder().decode([BollsVerseDTO].self, from: data)
            let cleaned = rawVerses.map {
                BibleVerse(verse: $0.verse, text: Self.cleanHTML($0.text))
            }.filter { !$0.text.isEmpty }
            if !cleaned.isEmpty {
                return cleaned
            }
        }
        throw BibleServiceError.networkFailed
    }

    private func searchBollsAPI(query: String, versionId: String) async throws -> [BibleSearchResult] {
        var components = URLComponents(string: "https://bolls.life/v2/find/\(versionId)")
        components?.queryItems = [
            URLQueryItem(name: "search", value: query),
            URLQueryItem(name: "limit", value: "35")
        ]
        guard let url = components?.url else { return [] }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            return []
        }
        let decoded = try JSONDecoder().decode(BollsSearchResponse.self, from: data)
        return decoded.results.map { item in
            BibleSearchResult(
                id: "\(versionId)-\(item.book)-\(item.chapter)-\(item.verse)",
                versionId: versionId,
                bookId: item.book,
                chapter: item.chapter,
                verse: item.verse,
                text: Self.cleanHTML(item.text)
            )
        }
    }

    private func slugCandidates(for versionId: String) -> [String] {
        switch versionId.uppercased() {
        case "RV1960", "RVR1960": return ["RV1960", "RVR1960"]
        case "RV1909": return ["RV1909", "RV1960"]
        case "NVI": return ["NVI", "NVI-Castellano", "NTV"]
        default: return [versionId]
        }
    }

    // MARK: - Disk Persistence

    private func cacheURL(versionId: String, bookId: Int, chapter: Int) -> URL {
        let safeVersion = versionId.replacingOccurrences(of: "/", with: "_")
        return RemaStorageConfig.bibleCacheDirectory
            .appendingPathComponent("\(safeVersion)_\(bookId)_\(chapter).json")
    }

    private func loadFromDisk(versionId: String, bookId: Int, chapter: Int) -> [BibleVerse]? {
        let url = cacheURL(versionId: versionId, bookId: bookId, chapter: chapter)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([BibleVerse].self, from: data)
    }

    private func saveToDisk(verses: [BibleVerse], versionId: String, bookId: Int, chapter: Int) {
        let url = cacheURL(versionId: versionId, bookId: bookId, chapter: chapter)
        if let data = try? JSONEncoder().encode(verses) {
            try? data.write(to: url, options: [.atomic])
        }
    }

    private static func countCachedChaptersOnDisk() -> Int {
        let dir = RemaStorageConfig.bibleCacheDirectory
        let files = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        return files.filter { $0.hasSuffix(".json") }.count
    }

    // MARK: - HTML Sanitizer (removes Strong's tags, footnotes, formatting markup)

    public static func cleanHTML(_ raw: String) -> String {
        var text = raw
        // Strip Strong's numbers like <S>1234</S> completely
        text = text.replacingOccurrences(of: "<S>.*?</S>", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "<sup>.*?</sup>", with: "", options: .regularExpression)
        // Replace line breaks with spaces
        text = text.replacingOccurrences(of: "<br\\s*/?>", with: " ", options: .regularExpression)
        // Remove remaining HTML tags
        text = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        // Decode common HTML entities
        let entities: [(String, String)] = [
            ("&quot;", "\""),
            ("&#39;", "'"),
            ("&apos;", "'"),
            ("&amp;", "&"),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&nbsp;", " "),
            ("&laquo;", "«"),
            ("&raquo;", "»")
        ]
        for (entity, replacement) in entities {
            text = text.replacingOccurrences(of: entity, with: replacement)
        }
        // Collapse extra whitespace
        text = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

public enum BibleServiceError: LocalizedError {
    case networkFailed
    case chapterUnavailableOffline

    public var errorDescription: String? {
        switch self {
        case .networkFailed:
            return "No se pudo conectar con el servidor bíblico."
        case .chapterUnavailableOffline:
            return "Este capítulo requiere conexión la primera vez para guardarse offline. Prueba los capítulos incluidos (Salmos 23, 91, 121, Proverbios 3, Isaías 41, Juan 3, Romanos 8, 1 Corintios 13, Filipenses 4) o conéctate a internet."
        }
    }
}

private struct BollsVerseDTO: Decodable {
    let verse: Int
    let text: String
}

private struct BollsSearchResponse: Decodable {
    let results: [BollsSearchResultDTO]
}

private struct BollsSearchResultDTO: Decodable {
    let book: Int
    let chapter: Int
    let verse: Int
    let text: String
}

private struct BollsLanguageGroup: Decodable {
    let language: String
    let translations: [BollsTranslationDTO]
}

private struct BollsTranslationDTO: Decodable {
    let short_name: String
    let full_name: String
}
