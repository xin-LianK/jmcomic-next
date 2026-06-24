import Foundation

@MainActor
final class ReaderViewModel: ObservableObject {
    @Published var imageURLs: [URL] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api: JMAPIClient

    init(api: JMAPIClient = .shared) {
        self.api = api
    }

    func load(id: Int) async {
        guard imageURLs.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            imageURLs = try await api.chapterImageURLs(id: id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
