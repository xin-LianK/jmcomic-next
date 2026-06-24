import Foundation

@MainActor
final class ExploreViewModel: ObservableObject {
    @Published var sections: [HomeSectionResponse] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api: JMAPIClient

    init(api: JMAPIClient = .shared) {
        self.api = api
    }

    func load() async {
        guard !isLoading, sections.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            sections = try await api.homeSections()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
