import Foundation

@MainActor
final class ReaderViewModel: ObservableObject {
    @Published var imageURLs: [URL] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api: JMAPIClient

    init(api: JMAPIClient? = nil) {
        self.api = api ?? .shared
    }

    func load(id: Int, localURLs: [URL]? = nil, force: Bool = false) async {
        guard force || imageURLs.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        imageURLs = []
        defer { isLoading = false }

        do {
            if let localURLs, !localURLs.isEmpty {
                imageURLs = localURLs
            } else {
                imageURLs = try await api.chapterImageURLs(id: id)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
