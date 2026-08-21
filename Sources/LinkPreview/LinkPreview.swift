import Foundation

public final class LinkPreview: Sendable {

    public static let shared = LinkPreview()

    private let fetcher: any HTMLFetching
    private let parser: any MetadataParsing
    private let validator: any URLValidating

    public init(
        fetcher: any HTMLFetching = URLSessionHTMLFetcher(),
        parser: any MetadataParsing = OpenGraphParser(),
        validator: any URLValidating = HEADRequestValidator()
    ) {
        self.fetcher = fetcher
        self.parser = parser
        self.validator = validator
    }

    public func fetchMetadata(of url: URL) async throws -> LinkPreviewMetadata {
        let html = try await fetcher.fetchHTML(from: url)
        let metadata = try parser.parse(html, url: url)
        return await droppingUnreachableMedia(in: metadata)
    }

    public func fetchMetadata(
        of url: URL,
        completion: @escaping @Sendable (LinkPreviewMetadata?) -> Void
    ) {
        Task {
            completion(try? await fetchMetadata(of: url))
        }
    }

    private func droppingUnreachableMedia(in metadata: LinkPreviewMetadata) async -> LinkPreviewMetadata {
        async let imageIsReachable = isReachable(metadata.imageURL)
        async let videoIsReachable = isReachable(metadata.videoURL)

        var validated = metadata
        if !(await imageIsReachable) { validated.imageURL = nil }
        if !(await videoIsReachable) { validated.videoURL = nil }
        return validated
    }

    private func isReachable(_ url: URL?) async -> Bool {
        guard let url else { return true }
        return await validator.isReachable(url)
    }

}
