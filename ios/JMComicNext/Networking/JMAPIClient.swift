import CommonCrypto
import Foundation

enum JMAPIError: LocalizedError {
    case invalidBaseURL
    case invalidResponse
    case apiError(String)
    case decryptFailed
    case emptyData
    case blockedResponse(String)
    case decodeFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "API 域名无效。"
        case .invalidResponse:
            return "服务器返回异常。"
        case .apiError(let message):
            return message
        case .decryptFailed:
            return "接口数据解密失败。"
        case .emptyData:
            return "服务器没有返回数据。"
        case .blockedResponse(let message):
            return message
        case .decodeFailed(let message):
            return message
        }
    }
}

@MainActor
final class JMAPIClient: ObservableObject {
    static let shared = JMAPIClient()

    @Published var baseURLString = "https://www.cdnhth.club"
    @Published var imageShunt = "1"
    @Published private(set) var imageHost = ""

    let apiCandidates = [
        "https://www.cdnhth.club",
        "https://www.cdnmhwscc.vip",
        "https://www.jmapiproxyxxx.vip",
        "https://www.cdnxxx-proxy.xyz",
        "https://www.jmeadpoolcdn.life"
    ]

    private let version = "1.8.2"
    private let secret = "185Hcomic3PAPP7R"
    private let session: URLSession
    private var isLoadingRemoteSetting = false

    private init(session: URLSession = .shared) {
        self.session = session
    }

    func homeSections() async throws -> [HomeSectionResponse] {
        async let settingsLoad: Void = loadRemoteSettingsIfNeeded()
        let sections: [HomeSectionResponse] = try await encryptedRequest(path: "promote")
        _ = await settingsLoad
        return sections
    }

    func weekData() async throws -> WeekResponse {
        try await encryptedRequest(path: "week")
    }

    func weekRecommend(page: Int, categoryID: String, typeID: String) async throws -> WeekRecommendComicResponse {
        try await encryptedRequest(
            path: "week/filter",
            queryItems: [
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "id", value: categoryID),
                URLQueryItem(name: "type", value: typeID)
            ]
        )
    }

    func search(query: String, page: Int = 1, order: String = "mr") async throws -> ComicListResponse {
        async let settingsLoad: Void = loadRemoteSettingsIfNeeded()
        let response: ComicListResponse = try await encryptedRequest(
            path: "search",
            queryItems: [
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "o", value: order),
                URLQueryItem(name: "search_query", value: query)
            ]
        )
        _ = await settingsLoad
        return response
    }

    func comicDetail(id: Int) async throws -> ComicDetail {
        async let settingsLoad: Void = loadRemoteSettingsIfNeeded()
        let detail: ComicDetail = try await encryptedRequest(path: "album", queryItems: [URLQueryItem(name: "id", value: "\(id)")])
        _ = await settingsLoad
        return detail
    }

    func chapterImageURLs(id: Int) async throws -> [URL] {
        let now = Int(Date().timeIntervalSince1970)
        let html = try await stringRequest(
            path: "chapter_view_template",
            queryItems: [
                URLQueryItem(name: "id", value: "\(id)"),
                URLQueryItem(name: "app_img_shunt", value: imageShunt),
                URLQueryItem(name: "mode", value: "vertical"),
                URLQueryItem(name: "page", value: "0"),
                URLQueryItem(name: "express", value: "off"),
                URLQueryItem(name: "v", value: "\(now)")
            ],
            validator: { HTMLChapterParser.containsChapterPayload($0) }
        )
        let urls = HTMLChapterParser.imageURLs(from: html)
        guard !urls.isEmpty else {
            throw JMAPIError.decodeFailed("章节图片解析失败，请切换图片分流或稍后重试。")
        }
        return urls
    }

    private func encryptedRequest<T: Decodable>(path: String, queryItems: [URLQueryItem] = []) async throws -> T {
        let token = tokenContext()
        var lastError: Error?

        for baseURL in requestBaseCandidates() {
            do {
                let request = try makeRequest(baseURLString: baseURL, path: path, queryItems: queryItems, token: token)
                let (data, response) = try await session.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      200..<300 ~= httpResponse.statusCode else {
                    throw JMAPIError.invalidResponse
                }

                guard let contentType = httpResponse.value(forHTTPHeaderField: "Content-Type"),
                      contentType.localizedCaseInsensitiveContains("json") else {
                    throw JMAPIError.blockedResponse(responsePreview(from: data))
                }

                let raw: EncryptedEnvelope
                do {
                    raw = try JSONDecoder().decode(EncryptedEnvelope.self, from: data)
                } catch {
                    throw JMAPIError.decodeFailed("接口返回格式无法解析：\(error.localizedDescription)")
                }
                guard raw.code == 200 else {
                    throw JMAPIError.apiError(raw.errorMsg ?? "API request failed with code \(raw.code).")
                }
                guard let encrypted = raw.data else {
                    throw JMAPIError.emptyData
                }

                guard let decrypted = AES.decryptBase64(encrypted, key: token.hash),
                      let decryptedData = decrypted.data(using: .utf8) else {
                    throw JMAPIError.decryptFailed
                }

                do {
                    let decoded = try JSONDecoder().decode(T.self, from: decryptedData)
                    if baseURL != baseURLString {
                        baseURLString = baseURL
                    }
                    return decoded
                } catch {
                    throw JMAPIError.decodeFailed("接口数据格式变化：\(error.localizedDescription)")
                }
            } catch {
                lastError = error
            }
        }
        throw lastError ?? JMAPIError.invalidBaseURL
    }

    private func stringRequest(
        path: String,
        queryItems: [URLQueryItem],
        validator: ((String) -> Bool)? = nil
    ) async throws -> String {
        let token = tokenContext()
        var lastError: Error?

        for baseURL in requestBaseCandidates() {
            do {
                let request = try makeRequest(baseURLString: baseURL, path: path, queryItems: queryItems, token: token)
                let (data, response) = try await session.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      200..<300 ~= httpResponse.statusCode else {
                    throw JMAPIError.invalidResponse
                }

                let text = String(data: data, encoding: .utf8) ?? ""
                if let validator, !validator(text) {
                    throw JMAPIError.decodeFailed("接口没有返回章节图片数据。")
                }
                if baseURL != baseURLString {
                    baseURLString = baseURL
                }
                return text
            } catch {
                lastError = error
            }
        }
        throw lastError ?? JMAPIError.invalidBaseURL
    }

    private func makeRequest(
        baseURLString: String,
        path: String,
        queryItems: [URLQueryItem],
        token: (timestamp: Int, hash: String)
    ) throws -> URLRequest {
        guard var components = URLComponents(string: baseURLString) else {
            throw JMAPIError.invalidBaseURL
        }

        let cleanPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        components.path = "/" + cleanPath
        components.queryItems = queryItems.isEmpty ? nil : queryItems

        guard let url = components.url else {
            throw JMAPIError.invalidBaseURL
        }

        var request = URLRequest(url: url)
        request.setValue("\(token.timestamp),\(version)", forHTTPHeaderField: "tokenparam")
        request.setValue(token.hash, forHTTPHeaderField: "token")
        request.setValue("okhttp/4.12.0", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 30
        return request
    }

    private func requestBaseCandidates() -> [String] {
        var seen = Set<String>()
        return ([baseURLString] + apiCandidates).filter { candidate in
            let normalized = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !normalized.isEmpty, !seen.contains(normalized) else { return false }
            seen.insert(normalized)
            return true
        }
    }

    private func loadRemoteSettingsIfNeeded() async {
        guard imageHost.isEmpty, !isLoadingRemoteSetting else { return }
        isLoadingRemoteSetting = true
        defer { isLoadingRemoteSetting = false }

        do {
            let setting: RemoteSettingResponse = try await encryptedRequest(path: "setting")
            imageHost = setting.imgHost
            if imageShunt.isEmpty, let firstShunt = setting.appShunts.first {
                imageShunt = firstShunt.key
            }
        } catch {
            // Cover URLs can fall back to API-provided image strings when settings are unavailable.
        }
    }

    private func responsePreview(from data: Data) -> String {
        let text = String(data: data.prefix(160), encoding: .utf8) ?? ""
        if text.localizedCaseInsensitiveContains("<html") || text.localizedCaseInsensitiveContains("<meta") {
            return "当前域名返回了网页而不是接口数据，请在设置里切换 API 域名后重试。"
        }
        return "当前域名没有返回 JSON 接口数据。"
    }

    private func tokenContext() -> (timestamp: Int, hash: String) {
        let timestamp = Int(Date().timeIntervalSince1970)
        return (timestamp, MD5.hex("\(timestamp)\(secret)"))
    }
}

private struct EncryptedEnvelope: Decodable {
    let code: Int
    let data: String?
    let errorMsg: String?
}

private struct RemoteSettingResponse: Decodable {
    let imgHost: String
    let appShunts: [ImageShunt]

    enum CodingKeys: String, CodingKey {
        case imgHost = "img_host"
        case appShunts = "app_shunts"
    }

    struct ImageShunt: Decodable {
        let title: String
        let key: String

        enum CodingKeys: String, CodingKey {
            case title
            case key
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = (try? container.decode(String.self, forKey: .title)) ?? ""
            if let value = try? container.decode(String.self, forKey: .key) {
                key = value
            } else if let value = try? container.decode(Int.self, forKey: .key) {
                key = String(value)
            } else {
                key = ""
            }
        }
    }
}

private enum MD5 {
    static func hex(_ string: String) -> String {
        let data = Data(string.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_MD5_DIGEST_LENGTH))
        data.withUnsafeBytes { buffer in
            _ = CC_MD5(buffer.baseAddress, CC_LONG(data.count), &digest)
        }
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

private enum AES {
    static func decryptBase64(_ base64: String, key: String) -> String? {
        guard let encryptedData = Data(base64Encoded: base64),
              let keyData = key.data(using: .utf8) else {
            return nil
        }

        var outputLength = 0
        var output = Data(count: encryptedData.count + kCCBlockSizeAES128)
        let outputCapacity = output.count
        let status = output.withUnsafeMutableBytes { outputBuffer in
            encryptedData.withUnsafeBytes { inputBuffer in
                keyData.withUnsafeBytes { keyBuffer in
                    CCCrypt(
                        CCOperation(kCCDecrypt),
                        CCAlgorithm(kCCAlgorithmAES),
                        CCOptions(kCCOptionECBMode + kCCOptionPKCS7Padding),
                        keyBuffer.baseAddress,
                        keyData.count,
                        nil,
                        inputBuffer.baseAddress,
                        encryptedData.count,
                        outputBuffer.baseAddress,
                        outputCapacity,
                        &outputLength
                    )
                }
            }
        }

        guard status == kCCSuccess else {
            return nil
        }
        output.removeSubrange(outputLength..<output.count)
        return String(data: output, encoding: .utf8)
    }
}

enum HTMLChapterParser {
    static func containsChapterPayload(_ html: String) -> Bool {
        !directImageURLs(from: html).isEmpty
            || (object(named: "result", in: html) != nil && object(named: "config", in: html) != nil)
    }

    static func imageURLs(from html: String) -> [URL] {
        let directURLs = directImageURLs(from: html)
        if !directURLs.isEmpty {
            return directURLs
        }

        guard let result = object(named: "result", in: html),
              let config = object(named: "config", in: html) else {
            return []
        }

        let imageNames = imageNames(from: result)
        guard !imageNames.isEmpty,
              let imageHost = stringValue(named: "imghost", in: config),
              let jmid = stringValue(named: "jmid", in: config) else {
            return []
        }
        let cache = stringValue(named: "cache", in: config) ?? ""

        return imageNames.compactMap { imageName in
            URL(string: "\(imageHost)/media/photos/\(jmid)/\(imageName)\(cache)")
        }
    }

    private static func directImageURLs(from html: String) -> [URL] {
        let pattern = #"https?:\\/\\/[^"'`\s<>]+\/media\/photos\/[^"'`\s<>]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return []
        }
        let range = NSRange(html.startIndex..<html.endIndex, in: html)
        var seen = Set<String>()
        return regex.matches(in: html, range: range).compactMap { match in
            guard let urlRange = Range(match.range, in: html) else { return nil }
            let value = String(html[urlRange])
                .replacingOccurrences(of: "\\/", with: "/")
            guard seen.insert(value).inserted else { return nil }
            return URL(string: value)
        }
    }

    private static func imageNames(from result: String) -> [String] {
        let pattern = #"images\s*:\s*\[([\s\S]*?)\]"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: result, range: NSRange(result.startIndex..<result.endIndex, in: result)),
              let arrayRange = Range(match.range(at: 1), in: result) else {
            return []
        }

        let arrayBody = String(result[arrayRange])
        let itemPattern = #"['"]([^'"]+)['"]"#
        guard let itemRegex = try? NSRegularExpression(pattern: itemPattern) else {
            return []
        }
        let range = NSRange(arrayBody.startIndex..<arrayBody.endIndex, in: arrayBody)
        return itemRegex.matches(in: arrayBody, range: range).compactMap { match in
            guard let itemRange = Range(match.range(at: 1), in: arrayBody) else { return nil }
            return String(arrayBody[itemRange])
        }
    }

    private static func stringValue(named name: String, in object: String) -> String? {
        let escapedName = NSRegularExpression.escapedPattern(for: name)
        let pattern = #"\b\#(escapedName)\b\s*:\s*(['"])(.*?)\1"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: object, range: NSRange(object.startIndex..<object.endIndex, in: object)),
              let valueRange = Range(match.range(at: 2), in: object) else {
            return nil
        }
        return String(object[valueRange])
    }

    private static func object(named name: String, in html: String) -> String? {
        let escapedName = NSRegularExpression.escapedPattern(for: name)
        let pattern = #"(?:const|let|var)?\s*(?:window\.)?\#(escapedName)\s*=\s*(\{[\s\S]*?\})\s*;?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return nil
        }
        let range = NSRange(html.startIndex..<html.endIndex, in: html)
        guard let match = regex.firstMatch(in: html, range: range),
              let objectRange = Range(match.range(at: 1), in: html) else {
            return nil
        }
        return String(html[objectRange])
    }
}
