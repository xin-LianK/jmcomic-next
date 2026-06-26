import Foundation

struct SavedComic: Identifiable, Codable, Hashable {
    let id: Int
    var name: String
    var author: String
    var image: String?
    var savedAt: Date

    var summary: ComicSummary {
        ComicSummary(id: id, name: name, author: author, image: image)
    }
}

struct ReadingProgress: Identifiable, Codable, Hashable {
    var id: Int { comicID }
    let comicID: Int
    var comicName: String
    var chapterID: Int
    var chapterName: String
    var chapterIndex: Int
    var updatedAt: Date
}

struct DownloadedChapter: Identifiable, Codable, Hashable {
    var id: Int { chapterID }
    let chapterID: Int
    var name: String
    var sort: String?
    var localPaths: [String]
    var status: DownloadStatus
}

struct DownloadedComic: Identifiable, Codable, Hashable {
    let id: Int
    var name: String
    var author: String
    var image: String?
    var progress: Double
    var status: DownloadStatus
    var updatedAt: Date
    var chapters: [DownloadedChapter]

    var summary: ComicSummary {
        ComicSummary(id: id, name: name, author: author, image: image)
    }
}

enum DownloadStatus: String, Codable, Hashable {
    case pending
    case downloading
    case complete
    case failed

    var title: String {
        switch self {
        case .pending: return "等待"
        case .downloading: return "下载中"
        case .complete: return "完成"
        case .failed: return "失败"
        }
    }
}

@MainActor
final class LocalLibraryStore: ObservableObject {
    @Published private(set) var favorites: [SavedComic] = []
    @Published private(set) var readingProgress: [ReadingProgress] = []
    @Published private(set) var downloads: [DownloadedComic] = []
    @Published var passcodeEnabled: Bool {
        didSet { UserDefaults.standard.set(passcodeEnabled, forKey: Keys.passcodeEnabled) }
    }
    @Published var passcode: String {
        didSet { UserDefaults.standard.set(passcode, forKey: Keys.passcode) }
    }
    @Published var isUnlocked = false

    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    init() {
        passcodeEnabled = UserDefaults.standard.bool(forKey: Keys.passcodeEnabled)
        passcode = UserDefaults.standard.string(forKey: Keys.passcode) ?? ""
        decoder.dateDecodingStrategy = .iso8601
        encoder.dateEncodingStrategy = .iso8601
        favorites = Self.load([SavedComic].self, from: Keys.favorites, decoder: decoder) ?? []
        readingProgress = Self.load([ReadingProgress].self, from: Keys.readingProgress, decoder: decoder) ?? []
        downloads = Self.load([DownloadedComic].self, from: Keys.downloads, decoder: decoder) ?? []
        isUnlocked = !passcodeEnabled
    }

    func isFavorite(_ comicID: Int) -> Bool {
        favorites.contains { $0.id == comicID }
    }

    func toggleFavorite(_ comic: ComicDetail) {
        if let index = favorites.firstIndex(where: { $0.id == comic.id }) {
            favorites.remove(at: index)
        } else {
            favorites.insert(
                SavedComic(
                    id: comic.id,
                    name: comic.name,
                    author: comic.authorLine,
                    image: nil,
                    savedAt: Date()
                ),
                at: 0
            )
        }
        persist(favorites, key: Keys.favorites)
    }

    func progress(for comicID: Int) -> ReadingProgress? {
        readingProgress.first { $0.comicID == comicID }
    }

    func updateProgress(comic: ComicDetail, chapter: ComicChapter, chapterIndex: Int) {
        let item = ReadingProgress(
            comicID: comic.id,
            comicName: comic.name,
            chapterID: chapter.id,
            chapterName: chapter.displayName,
            chapterIndex: chapterIndex,
            updatedAt: Date()
        )
        readingProgress.removeAll { $0.comicID == comic.id }
        readingProgress.insert(item, at: 0)
        persist(readingProgress, key: Keys.readingProgress)
    }

    func unlock(with candidate: String) -> Bool {
        let expected = passcode.trimmingCharacters(in: .whitespacesAndNewlines)
        if !passcodeEnabled || (!expected.isEmpty && candidate == expected) {
            isUnlocked = true
            return true
        }
        return false
    }

    func setPasscodeEnabled(_ enabled: Bool) {
        passcodeEnabled = enabled
        if enabled, passcode.isEmpty {
            passcode = "0000"
        }
        isUnlocked = !enabled
    }

    func downloadedComic(for id: Int) -> DownloadedComic? {
        downloads.first { $0.id == id }
    }

    func startDownload(comic: ComicDetail, api: JMAPIClient) {
        let author = comic.authorLine
        upsertDownload(
            DownloadedComic(
                id: comic.id,
                name: comic.name,
                author: author,
                image: nil,
                progress: 0,
                status: .pending,
                updatedAt: Date(),
                chapters: comic.series.map {
                    DownloadedChapter(chapterID: $0.id, name: $0.displayName, sort: $0.sort, localPaths: [], status: .pending)
                }
            )
        )

        Task {
            await download(comic: comic, author: author, api: api)
        }
    }

    private func download(comic: ComicDetail, author: String, api: JMAPIClient) async {
        setDownloadStatus(comicID: comic.id, status: .downloading, progress: 0)
        let chapters = comic.series.isEmpty ? [ComicChapter(id: comic.id, name: "本篇", sort: "1")] : comic.series
        let root = downloadsRoot().appendingPathComponent("\(comic.id)", isDirectory: true)

        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            var downloadedChapters: [DownloadedChapter] = []

            for (chapterOffset, chapter) in chapters.enumerated() {
                updateChapterStatus(comicID: comic.id, chapterID: chapter.id, status: .downloading, localPaths: nil)

                let downloaded: DownloadedChapter
                do {
                    let urls = try await api.chapterImageURLs(id: chapter.id)
                    let chapterDir = root.appendingPathComponent("\(chapter.id)", isDirectory: true)
                    try FileManager.default.createDirectory(at: chapterDir, withIntermediateDirectories: true)

                    var paths: [String] = []
                    for (imageOffset, url) in urls.enumerated() {
                        var request = URLRequest(url: url)
                        request.setValue("okhttp/4.12.0", forHTTPHeaderField: "User-Agent")
                        let (source, response) = try await URLSession.shared.data(for: request)
                        guard let httpResponse = response as? HTTPURLResponse,
                              200..<300 ~= httpResponse.statusCode else {
                            continue
                        }
                        let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
                        let file = chapterDir.appendingPathComponent(String(format: "%04d.%@", imageOffset + 1, ext))
                        try source.write(to: file, options: .atomic)
                        paths.append(file.path)
                    }

                    downloaded = DownloadedChapter(
                        chapterID: chapter.id,
                        name: chapter.displayName,
                        sort: chapter.sort,
                        localPaths: paths,
                        status: paths.isEmpty ? .failed : .complete
                    )
                } catch {
                    downloaded = DownloadedChapter(
                        chapterID: chapter.id,
                        name: chapter.displayName,
                        sort: chapter.sort,
                        localPaths: [],
                        status: .failed
                    )
                }

                downloadedChapters.append(downloaded)
                updateChapterStatus(comicID: comic.id, chapterID: chapter.id, status: downloaded.status, localPaths: downloaded.localPaths)
                setDownloadStatus(
                    comicID: comic.id,
                    status: .downloading,
                    progress: Double(chapterOffset + 1) / Double(chapters.count)
                )
            }

            upsertDownload(
                DownloadedComic(
                    id: comic.id,
                    name: comic.name,
                    author: author,
                    image: nil,
                    progress: 1,
                    status: downloadedChapters.contains { $0.status == .complete } ? .complete : .failed,
                    updatedAt: Date(),
                    chapters: downloadedChapters
                )
            )
        } catch {
            setDownloadStatus(comicID: comic.id, status: .failed, progress: 0)
        }
    }

    private func upsertDownload(_ item: DownloadedComic) {
        downloads.removeAll { $0.id == item.id }
        downloads.insert(item, at: 0)
        persist(downloads, key: Keys.downloads)
    }

    private func setDownloadStatus(comicID: Int, status: DownloadStatus, progress: Double) {
        guard let index = downloads.firstIndex(where: { $0.id == comicID }) else { return }
        downloads[index].status = status
        downloads[index].progress = progress
        downloads[index].updatedAt = Date()
        persist(downloads, key: Keys.downloads)
    }

    private func updateChapterStatus(comicID: Int, chapterID: Int, status: DownloadStatus, localPaths: [String]?) {
        guard let comicIndex = downloads.firstIndex(where: { $0.id == comicID }),
              let chapterIndex = downloads[comicIndex].chapters.firstIndex(where: { $0.chapterID == chapterID }) else {
            return
        }
        downloads[comicIndex].chapters[chapterIndex].status = status
        if let localPaths {
            downloads[comicIndex].chapters[chapterIndex].localPaths = localPaths
        }
        downloads[comicIndex].updatedAt = Date()
        persist(downloads, key: Keys.downloads)
    }

    private func downloadsRoot() -> URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("JMDownloads", isDirectory: true)
    }

    private func persist<T: Encodable>(_ value: T, key: String) {
        guard let data = try? encoder.encode(value) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    private static func load<T: Decodable>(_ type: T.Type, from key: String, decoder: JSONDecoder) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private enum Keys {
        static let favorites = "jm.local.favorites"
        static let readingProgress = "jm.local.readingProgress"
        static let downloads = "jm.local.downloads"
        static let passcodeEnabled = "jm.local.passcodeEnabled"
        static let passcode = "jm.local.passcode"
    }
}
