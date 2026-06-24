import Foundation

@MainActor
final class SearchViewModel: ObservableObject {
    @Published var query = ""
    @Published var results: [ComicSummary] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var order = SearchOrder.latest

    private let api: JMAPIClient

    init(api: JMAPIClient = .shared) {
        self.api = api
    }

    func submit() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let response = try await api.search(query: trimmed, order: order.rawValue)
            results = response.comics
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
