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

    func coverURL(imageHost: String) -> URL? {
        let cleanHost = imageHost
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if !cleanHost.isEmpty, id > 0 {
            return URL(string: "\(cleanHost)/media/albums/\(id)_3x4.jpg")
        }

        guard let image, !image.isEmpty else { return nil }
        if image.hasPrefix("http") {
            return URL(string: image)
        }
        if !cleanHost.isEmpty, image.hasPrefix("/") {
            return URL(string: "\(cleanHost)\(image)")
        }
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

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        searchQuery = container.decodeLossyString(forKey: .searchQuery) ?? ""
        total = container.decodeLossyString(forKey: .total) ?? "0"
        redirectAid = container.decodeLossyString(forKey: .redirectAid)
        content = try container.decodeIfPresent([ComicListItemResponse].self, forKey: .content) ?? []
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

    init(id: String, title: String, slug: String = "", type: String, filterValue: String = "", content: [ComicListItemResponse]) {
        self.id = id
        self.title = title
        self.slug = slug
        self.type = type
        self.filterValue = filterValue
        self.content = content
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossyString(forKey: .id) ?? UUID().uuidString
        title = container.decodeLossyString(forKey: .title) ?? ""
        slug = container.decodeLossyString(forKey: .slug) ?? ""
        type = container.decodeLossyString(forKey: .type) ?? ""
        filterValue = container.decodeLossyString(forKey: .filterValue) ?? ""
        content = try container.decodeIfPresent([ComicListItemResponse].self, forKey: .content) ?? []
    }

    var comics: [ComicSummary] {
        content.map(\.comic)
    }
}

struct WeekResponse: Decodable {
    let categories: [WeekCategory]
    let type: [WeekType]

    struct WeekCategory: Decodable, Hashable {
        let id: String
        let title: String
        let time: String
    }

    struct WeekType: Decodable, Hashable {
        let id: String
        let title: String
    }
}

struct WeekRecommendComicResponse: Decodable {
    let total: Int
    let list: [ComicListItemResponse]

    enum CodingKeys: String, CodingKey {
        case total
        case list
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        total = container.decodeLossyInt(forKey: .total) ?? 0
        list = try container.decodeIfPresent([ComicListItemResponse].self, forKey: .list) ?? []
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

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossyString(forKey: .id) ?? "0"
        author = container.decodeLossyString(forKey: .author) ?? ""
        description = container.decodeLossyString(forKey: .description)
        name = container.decodeLossyString(forKey: .name) ?? ""
        image = container.decodeLossyString(forKey: .image) ?? ""
        category = try container.decodeIfPresent(ComicCategory.self, forKey: .category) ?? ComicCategory()
        categorySub = try container.decodeIfPresent(ComicCategory.self, forKey: .categorySub) ?? ComicCategory()
        liked = (try? container.decodeIfPresent(Bool.self, forKey: .liked)) ?? false
        isFavorite = (try? container.decodeIfPresent(Bool.self, forKey: .isFavorite)) ?? false
        updateAt = container.decodeLossyInt(forKey: .updateAt) ?? 0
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

    init(id: String? = nil, title: String? = nil) {
        self.id = id
        self.title = title
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossyString(forKey: .id)
        title = container.decodeLossyString(forKey: .title)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
    }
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

    init(
        id: Int,
        name: String,
        description: String,
        author: [String],
        totalViews: Int,
        likes: Int,
        commentTotal: Int,
        tags: [String],
        actors: [String],
        works: [String],
        isFavorite: Bool,
        liked: Bool,
        relatedList: [RelatedComicResponse],
        series: [ComicChapter],
        seriesId: String,
        price: String,
        purchased: Bool
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.author = author
        self.totalViews = totalViews
        self.likes = likes
        self.commentTotal = commentTotal
        self.tags = tags
        self.actors = actors
        self.works = works
        self.isFavorite = isFavorite
        self.liked = liked
        self.relatedList = relatedList
        self.series = series
        self.seriesId = seriesId
        self.price = price
        self.purchased = purchased
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossyInt(forKey: .id) ?? 0
        name = container.decodeLossyString(forKey: .name) ?? ""
        description = container.decodeLossyString(forKey: .description) ?? ""
        author = container.decodeLossyStringArray(forKey: .author)
        totalViews = container.decodeLossyInt(forKey: .totalViews) ?? 0
        likes = container.decodeLossyInt(forKey: .likes) ?? 0
        commentTotal = container.decodeLossyInt(forKey: .commentTotal) ?? 0
        tags = container.decodeLossyStringArray(forKey: .tags)
        actors = container.decodeLossyStringArray(forKey: .actors)
        works = container.decodeLossyStringArray(forKey: .works)
        isFavorite = container.decodeLossyBool(forKey: .isFavorite) ?? false
        liked = container.decodeLossyBool(forKey: .liked) ?? false
        relatedList = try container.decodeIfPresent([RelatedComicResponse].self, forKey: .relatedList) ?? []
        series = try container.decodeIfPresent([ComicChapter].self, forKey: .series) ?? []
        seriesId = container.decodeLossyString(forKey: .seriesId) ?? ""
        price = container.decodeLossyString(forKey: .price) ?? ""
        purchased = container.decodeLossyBool(forKey: .purchased) ?? false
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

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case author
        case image
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossyString(forKey: .id) ?? "0"
        name = container.decodeLossyString(forKey: .name) ?? ""
        author = container.decodeLossyString(forKey: .author) ?? ""
        image = container.decodeLossyString(forKey: .image) ?? ""
    }

    var comic: ComicSummary {
        ComicSummary(id: Int(id) ?? 0, name: name, author: author, image: image)
    }
}

struct ComicChapter: Identifiable, Hashable, Decodable {
    let id: Int
    let name: String
    let sort: String?

    var displayName: String {
        if !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return name
        }
        if let sort, !sort.isEmpty {
            return "章节 \(sort)"
        }
        return "本篇"
    }

    func directoryTitle(index: Int, comicTitle: String) -> String {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanName.isEmpty {
            return cleanName
        }
        if index == 0, sort == nil || sort?.isEmpty == true {
            let cleanComicTitle = comicTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleanComicTitle.isEmpty {
                return cleanComicTitle
            }
        }
        if let sort, !sort.isEmpty {
            return "章节 \(sort)"
        }
        return "章节 \(index + 1)"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawId = container.decodeLossyString(forKey: .id) ?? "0"
        id = Int(rawId) ?? 0
        name = container.decodeLossyString(forKey: .name)
            ?? container.decodeLossyString(forKey: .title)
            ?? container.decodeLossyString(forKey: .chapterName)
            ?? container.decodeLossyString(forKey: .chapterTitle)
            ?? ""
        sort = container.decodeLossyString(forKey: .sort)
    }

    init(id: Int, name: String, sort: String? = nil) {
        self.id = id
        self.name = name
        self.sort = sort
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case title
        case chapterName = "chapter_name"
        case chapterTitle = "chapter_title"
        case sort
    }
}

private extension KeyedDecodingContainer {
    func decodeLossyString(forKey key: Key) -> String? {
        if let value = try? decodeIfPresent(String.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(Int.self, forKey: key) {
            return String(value)
        }
        if let value = try? decodeIfPresent(Double.self, forKey: key) {
            return String(value)
        }
        if let value = try? decodeIfPresent(Bool.self, forKey: key) {
            return String(value)
        }
        return nil
    }

    func decodeLossyInt(forKey key: Key) -> Int? {
        if let value = try? decodeIfPresent(Int.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(String.self, forKey: key) {
            return Int(value)
        }
        return nil
    }

    func decodeLossyBool(forKey key: Key) -> Bool? {
        if let value = try? decodeIfPresent(Bool.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(Int.self, forKey: key) {
            return value != 0
        }
        if let value = try? decodeIfPresent(String.self, forKey: key) {
            let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if ["true", "1", "yes"].contains(normalized) { return true }
            if ["false", "0", "no", ""].contains(normalized) { return false }
        }
        return nil
    }

    func decodeLossyStringArray(forKey key: Key) -> [String] {
        if let values = try? decodeIfPresent([String].self, forKey: key) {
            return values
        }
        if let value = decodeLossyString(forKey: key), !value.isEmpty {
            return [value]
        }
        return []
    }
}
