import Foundation

struct APIEnvelope<T: Decodable>: Decodable {
    let code: Int
    let data: T?
    let errorMsg: String?
}

struct ComicSummary: Identifiable, Hashable, Decodable {
    let id: Int
    let name: String
    let author: String
    let synopsis: String
    let image: String?
    let tags: [String]

    var imageURL: URL? {
        guard let image, !image.isEmpty else { return nil }
        return URL(string: image)
    }

    init(id: Int, name: String, author: String, synopsis: String = "", image: String? = nil, tags: [String] = []) {
        self.id = id
        self.name = name
        self.author = author
        self.synopsis = synopsis
        self.image = image
        self.tags = tags
    }
}

struct ComicListResponse: Decodable {
    let searchQuery: String
    let total: String
    let redirectAid: String?
    let content: [ComicListItemResponse]

    enum CodingKeys: String, CodingKey {
        case searchQuery = "search_query"
        case total
        case redirectAid = "redirect_aid"
        case content
    }

    var comics: [ComicSummary] {
        content.map(\.comic)
    }
}

struct HomeSectionResponse: Identifiable, Decodable {
    let id: String
    let title: String
    let slug: String
    let type: String
    let filterValue: String
    let content: [ComicListItemResponse]

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case slug
        case type
        case filterValue = "filter_val"
        case content
    }

    var comics: [ComicSummary] {
        content.map(\.comic)
    }
}

struct ComicListItemResponse: Decodable {
    let id: String
    let author: String
    let description: String?
    let name: String
    let image: String
    let category: ComicCategory
    let categorySub: ComicCategory
    let liked: Bool
    let isFavorite: Bool
    let updateAt: Int

    enum CodingKeys: String, CodingKey {
        case id
        case author
        case description
        case name
        case image
        case category
        case categorySub = "category_sub"
        case liked
        case isFavorite = "is_favorite"
        case updateAt = "update_at"
    }

    var comic: ComicSummary {
        ComicSummary(
            id: Int(id) ?? 0,
            name: name,
            author: author,
            synopsis: description ?? "",
            image: image,
            tags: [category.title, categorySub.title].compactMap { $0 }.filter { !$0.isEmpty }
        )
    }
}

struct ComicCategory: Hashable, Decodable {
    let id: String?
    let title: String?
}

struct ComicDetail: Identifiable, Decodable {
    let id: Int
    let name: String
    let description: String
    let author: [String]
    let totalViews: Int
    let likes: Int
    let commentTotal: Int
    let tags: [String]
    let actors: [String]
    let works: [String]
    let isFavorite: Bool
    let liked: Bool
    let relatedList: [RelatedComicResponse]
    let series: [ComicChapter]
    let seriesId: String
    let price: String
    let purchased: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case description
        case author
        case totalViews = "total_views"
        case likes
        case commentTotal = "comment_total"
        case tags
        case actors
        case works
        case isFavorite = "is_favorite"
        case liked
        case relatedList = "related_list"
        case series
        case seriesId = "series_id"
        case price
        case purchased
    }

    var authorLine: String {
        author.joined(separator: " / ")
    }

    var relatedComics: [ComicSummary] {
        relatedList.map(\.comic)
    }
}

struct RelatedComicResponse: Decodable {
    let id: String
    let name: String
    let author: String
    let image: String

    var comic: ComicSummary {
        ComicSummary(id: Int(id) ?? 0, name: name, author: author, image: image)
    }
}

struct ComicChapter: Identifiable, Hashable, Decodable {
    let id: Int
    let name: String
    let sort: String?

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawId = try container.decode(String.self, forKey: .id)
        id = Int(rawId) ?? 0
        name = try container.decode(String.self, forKey: .name)
        sort = try container.decodeIfPresent(String.self, forKey: .sort)
    }

    init(id: Int, name: String, sort: String? = nil) {
        self.id = id
        self.name = name
        self.sort = sort
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case sort
    }
}
