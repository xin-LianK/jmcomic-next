import Foundation

@MainActor
final class ExploreViewModel: ObservableObject {
    @Published var sections: [HomeSectionResponse] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let api: JMAPIClient

    init(api: JMAPIClient? = nil) {
        self.api = api ?? .shared
    }

    func load() async {
        guard !isLoading, sections.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let promoted = api.homeSections()
            var loadedSections = try await promoted
            if let hanSection = try? await loadHanmanSection() {
                loadedSections.insert(hanSection, at: 0)
            }
            sections = loadedSections
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadHanmanSection() async throws -> HomeSectionResponse {
        let week = try await api.weekData()
        guard let category = week.categories.first else {
            throw JMAPIError.emptyData
        }
        let type = week.type.first { $0.id.localizedCaseInsensitiveContains("han") || $0.title.contains("韓") || $0.title.contains("韩") }
            ?? week.type.first
        guard let type else {
            throw JMAPIError.emptyData
        }

        var page = 1
        var total = Int.max
        var items: [ComicListItemResponse] = []

        while items.count < total, page <= 5 {
            let response = try await api.weekRecommend(page: page, categoryID: category.id, typeID: type.id)
            total = response.total
            items.append(contentsOf: response.list.filter { item in
                !items.contains { $0.id == item.id }
            })
            if response.list.isEmpty { break }
            page += 1
        }

        return HomeSectionResponse(
            id: "hanman-\(category.id)-\(type.id)",
            title: "韩漫更新",
            slug: type.id,
            type: "hanman",
            filterValue: category.id,
            content: items
        )
    }
}
