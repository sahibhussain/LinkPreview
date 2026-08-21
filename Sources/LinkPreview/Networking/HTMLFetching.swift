import Foundation

public protocol HTMLFetching: Sendable {
    func fetchHTML(from url: URL) async throws -> String
}

public struct URLSessionHTMLFetcher: HTMLFetching {

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchHTML(from url: URL) async throws -> String {
        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw LinkPreviewError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw LinkPreviewError.unsuccessfulStatusCode(httpResponse.statusCode)
        }
        guard let html = Self.decode(data, declaredEncodingName: httpResponse.textEncodingName) else {
            throw LinkPreviewError.undecodableHTML
        }
        return html
    }

    private static func decode(_ data: Data, declaredEncodingName: String?) -> String? {
        if let declaredEncodingName {
            let identifier = CFStringConvertIANACharSetNameToEncoding(declaredEncodingName as CFString)
            if identifier != kCFStringEncodingInvalidId {
                let encoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(identifier))
                if let decoded = String(data: data, encoding: encoding) { return decoded }
            }
        }
        return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
    }

}
