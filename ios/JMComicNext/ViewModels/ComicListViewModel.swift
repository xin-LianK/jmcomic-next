import Foundation

enum ComicListMode {
    case week(categoryID: String, typeID: String)
    case search(query: String)
    case staticItems([ComicSummary])
}

@MainActor
final class ComicListViewModel: ObservableObject {
    @Published var comics: [ComicSummary]
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var currentPage = 0
    @Published var totalCount = 0

    private let mode: ComicListMode
    private let api: JMAPIClient

    init(mode: ComicListMode, seed: [ComicSummary] = [], api: JMAPIClient? = nil) {
        self.mode = mode
        self.comics = seed
        self.api = api ?? .shared
        if case .staticItems(let items) = mode {
            comics = items
            totalCount = items.count
        }
    }

    var hasMore: Bool {
        switch mode {
        case .staticItems:
            return false
        case .week, .search:
            return currentPage == 0 || currentPage * 20 < totalCount
        }
    }

    func load(reset: Bool = false) async {
        guard !isLoading else { return }
        guard reset || hasMore else { return }

        if reset {
            currentPage = 0
            totalCount = 0
        }

        switch mode {
        case .staticItems:
            return
        case .week, .search:
            break
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let nextPage = currentPage + 1
            let pageComics: [ComicSummary]
            let total: Int

            switch mode {
            case .week(let categoryID, let typeID):
                let response = try await api.weekRecommend(page: nextPage, categoryID: categoryID, typeID: typeID)
                pageComics = response.list.map(\.comic)
                total = response.total
            case .search(let query):
                let response = try await api.search(query: query, page: nextPage)
                if let redirect = response.redirectAid.flatMap({ Int($0) }) {
                    pageComics = [ComicSummary(id: redirect, name: query, author: "", image: nil)]
                    total = 1
                } else {
                    pageComics = response.comics
                    total = Int(response.total) ?? response.content.count
                }
            case .staticItems:
                return
            }

            currentPage = nextPage
            totalCount = total
            let existing = reset ? Set<Int>() : Set(comics.map(\.id))
            let uniquePage = pageComics.filter { !existing.contains($0.id) }
            if reset {
                comics = uniquePage
            } else {
                comics.append(contentsOf: uniquePage)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
