import Foundation

@MainActor
final class ComicDetailViewModel: ObservableObject {
    @Published var comic: ComicDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api: JMAPIClient

    init(api: JMAPIClient? = nil) {
        self.api = api ?? .shared
    }

    func load(id: Int) async {
        guard comic?.id != id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            comic = try await api.comicDetail(id: id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
