import Foundation

@MainActor
final class SearchViewModel: ObservableObject {
    @Published var query = ""
    @Published var results: [ComicSummary] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var order = SearchOrder.latest
    @Published var currentPage = 0
    @Published var totalCount = 0
    @Published var redirectComicID: Int?

    private let api: JMAPIClient
    private var loadedQuery = ""

    init(api: JMAPIClient? = nil, initialQuery: String = "") {
        self.api = api ?? .shared
        query = initialQuery
    }

    var hasMore: Bool {
        currentPage * 20 < totalCount
    }

    func submit(reset: Bool = true) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if reset || loadedQuery != trimmed {
            currentPage = 0
            totalCount = 0
            results = []
            redirectComicID = nil
            loadedQuery = trimmed
        }

        guard !isLoading else { return }
        guard reset || hasMore || currentPage == 0 else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let nextPage = currentPage + 1
            let response = try await api.search(query: trimmed, page: nextPage, order: order.rawValue)
            totalCount = Int(response.total) ?? response.content.count
            currentPage = nextPage
            if let redirect = response.redirectAid.flatMap({ Int($0) }) {
                redirectComicID = redirect
                results = [ComicSummary(id: redirect, name: trimmed, author: "", image: nil)]
                return
            }
            let pageResults = response.comics
            if reset {
                results = pageResults
            } else {
                let existing = Set(results.map(\.id))
                results.append(contentsOf: pageResults.filter { !existing.contains($0.id) })
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

enum SearchOrder: String, CaseIterable, Identifiable, Hashable {
    case latest = "mr"
    case viewed = "mv"
    case liked = "tf"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .latest: return "最新"
        case .viewed: return "热读"
        case .liked: return "好评"
        }
    }
}
