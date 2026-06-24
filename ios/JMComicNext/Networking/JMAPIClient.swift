import CommonCrypto
import Foundation

enum JMAPIError: LocalizedError {
    case invalidBaseURL
    case invalidResponse
    case apiError(String)
    case decryptFailed
    case emptyData

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "API host is invalid."
        case .invalidResponse:
            return "Server returned an invalid response."
        case .apiError(let message):
            return message
        case .decryptFailed:
            return "Could not decrypt API data."
        case .emptyData:
            return "Server returned no data."
        }
    }
}

@MainActor
final class JMAPIClient: ObservableObject {
    static let shared = JMAPIClient()

    @Published var baseURLString = "https://www.cdnhth.club"
    @Published var imageShunt = "1"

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

    private init(session: URLSession = .shared) {
        self.session = session
    }

    func homeSections() async throws -> [HomeSectionResponse] {
        try await encryptedRequest(path: "promote")
    }

    func search(query: String, page: Int = 1, order: String = "mr") async throws -> ComicListResponse {
        try await encryptedRequest(
            path: "search",
            queryItems: [
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "o", value: order),
                URLQueryItem(name: "search_query", value: query)
            ]
        )
    }

    func comicDetail(id: Int) async throws -> ComicDetail {
        try await encryptedRequest(path: "album", queryItems: [URLQueryItem(name: "id", value: "\(id)")])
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
            ]
        )
        return HTMLChapterParser.imageURLs(from: html)
    }

    private func encryptedRequest<T: Decodable>(path: String, queryItems: [URLQueryItem] = []) async throws -> T {
        let request = try makeRequest(path: path, queryItems: queryItems)
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode.map({ 200..<300 ~= $0 }) == true else {
            throw JMAPIError.invalidResponse
        }

        let raw = try JSONDecoder().decode(EncryptedEnvelope.self, from: data)
        guard raw.code == 200 else {
            throw JMAPIError.apiError(raw.errorMsg ?? "API request failed with code \(raw.code).")
        }
        guard let encrypted = raw.data else {
            throw JMAPIError.emptyData
        }

        let token = tokenContext()
        guard let decrypted = AES.decryptBase64(encrypted, key: token.hash),
              let decryptedData = decrypted.data(using: .utf8) else {
            throw JMAPIError.decryptFailed
        }

        return try JSONDecoder().decode(T.self, from: decryptedData)
    }

    private func stringRequest(path: String, queryItems: [URLQueryItem]) async throws -> String {
        let request = try makeRequest(path: path, queryItems: queryItems)
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode.map({ 200..<300 ~= $0 }) == true else {
            throw JMAPIError.invalidResponse
        }
        return String(data: data, encoding: .utf8) ?? ""
    }

    private func makeRequest(path: String, queryItems: [URLQueryItem]) throws -> URLRequest {
        guard var components = URLComponents(string: baseURLString) else {
            throw JMAPIError.invalidBaseURL
        }

        let cleanPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        components.path = "/" + cleanPath
        components.queryItems = queryItems.isEmpty ? nil : queryItems

        guard let url = components.url else {
            throw JMAPIError.invalidBaseURL
        }

        let token = tokenContext()
        var request = URLRequest(url: url)
        request.setValue("\(token.timestamp),\(version)", forHTTPHeaderField: "tokenparam")
        request.setValue(token.hash, forHTTPHeaderField: "token")
        request.timeoutInterval = 30
        return request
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
                        output.count,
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
    static func imageURLs(from html: String) -> [URL] {
        guard let result = object(named: "result", in: html),
              let config = object(named: "config", in: html),
              let resultData = result.data(using: .utf8),
              let configData = config.data(using: .utf8) else {
            return []
        }

        struct Result: Decodable { let images: [String] }
        struct Config: Decodable {
            let imghost: String
            let jmid: String
            let cache: String
        }

        guard let imageNames = try? JSONDecoder().decode(Result.self, from: resultData).images,
              let config = try? JSONDecoder().decode(Config.self, from: configData) else {
            return []
        }

        return imageNames.compactMap { imageName in
            URL(string: "\(config.imghost)/media/photos/\(config.jmid)/\(imageName)\(config.cache)")
        }
    }

    private static func object(named name: String, in html: String) -> String? {
        let pattern = #"const \#(name)\s*=\s*(\{[\s\S]*?\});"#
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
