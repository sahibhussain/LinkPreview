import Foundation
import Testing
@testable import LinkPreview

private let pageURL = URL(string: "https://example.com/page")!

private let pageHTML = """
<html><head>
<meta property="og:title" content="A Page">
<meta property="og:image" content="/hero.png">
<meta property="og:video" content="/clip.mp4">
</head></html>
"""

private func subject(html: String = pageHTML, mediaIsReachable: Bool = true) -> LinkPreview {
    LinkPreview(
        fetcher: StubHTMLFetcher(html: html),
        parser: OpenGraphParser(),
        validator: StubURLValidator(reachable: mediaIsReachable)
    )
}

@Suite struct LinkPreviewTests {

    @Test func keepsReachableMedia() async throws {
        let metadata = try await subject(mediaIsReachable: true).fetchMetadata(of: pageURL)

        #expect(metadata.title == "A Page")
        #expect(metadata.imageURL == URL(string: "https://example.com/hero.png"))
        #expect(metadata.videoURL == URL(string: "https://example.com/clip.mp4"))
    }

    @Test func dropsUnreachableMedia() async throws {
        let metadata = try await subject(mediaIsReachable: false).fetchMetadata(of: pageURL)

        #expect(metadata.title == "A Page")
        #expect(metadata.imageURL == nil)
        #expect(metadata.videoURL == nil)
    }

    @Test func propagatesFetchFailure() async {
        let sut = LinkPreview(
            fetcher: FailingHTMLFetcher(error: LinkPreviewError.unsuccessfulStatusCode(404)),
            parser: OpenGraphParser(),
            validator: StubURLValidator(reachable: true)
        )

        await #expect(throws: LinkPreviewError.unsuccessfulStatusCode(404)) {
            try await sut.fetchMetadata(of: pageURL)
        }
    }

    @Test func appliesTheStatusCheckOnTheCompletionPath() async {
        let sut = LinkPreview(
            fetcher: FailingHTMLFetcher(error: LinkPreviewError.unsuccessfulStatusCode(500)),
            parser: OpenGraphParser(),
            validator: StubURLValidator(reachable: true)
        )

        let preview: LinkPreviewMetadata? = await withCheckedContinuation { continuation in
            sut.fetchMetadata(of: pageURL) { continuation.resume(returning: $0) }
        }

        #expect(preview == nil)
    }

    @Test func completionPathDropsUnreachableMedia() async {
        let sut = subject(mediaIsReachable: false)

        let preview: LinkPreviewMetadata? = await withCheckedContinuation { continuation in
            sut.fetchMetadata(of: pageURL) { continuation.resume(returning: $0) }
        }

        #expect(preview?.title == "A Page")
        #expect(preview?.imageURL == nil)
    }

    @Test func validatesBothMediaURLsExactlyOnce() async throws {
        let spy = SpyURLValidator(reachable: true)
        let sut = LinkPreview(fetcher: StubHTMLFetcher(html: pageHTML), parser: OpenGraphParser(), validator: spy)

        _ = try await sut.fetchMetadata(of: pageURL)

        let checked = await spy.checkedURLs
        #expect(checked.count == 2)
        #expect(Set(checked) == [URL(string: "https://example.com/hero.png")!,
                                URL(string: "https://example.com/clip.mp4")!])
    }

    @Test func doesNotValidateAbsentMediaURLs() async throws {
        let spy = SpyURLValidator(reachable: true)
        let sut = LinkPreview(
            fetcher: StubHTMLFetcher(html: #"<html><head><meta property="og:title" content="A Page"></head></html>"#),
            parser: OpenGraphParser(),
            validator: spy
        )

        _ = try await sut.fetchMetadata(of: pageURL)

        #expect(await spy.checkedURLs.isEmpty)
    }

    @Test func validatesOnlyTheImageWhenThereIsNoVideo() async throws {
        let spy = SpyURLValidator(reachable: false)
        let sut = LinkPreview(
            fetcher: StubHTMLFetcher(html: #"<html><head><meta property="og:image" content="/hero.png"></head></html>"#),
            parser: OpenGraphParser(),
            validator: spy
        )

        let metadata = try await sut.fetchMetadata(of: pageURL)

        #expect(await spy.checkedURLs == [URL(string: "https://example.com/hero.png")!])
        #expect(metadata.imageURL == nil)
    }

    @Test func propagatesForeignErrorsUnchanged() async {
        let sut = LinkPreview(
            fetcher: FailingHTMLFetcher(error: URLError(.timedOut)),
            parser: OpenGraphParser(),
            validator: StubURLValidator(reachable: true)
        )

        await #expect(throws: URLError(.timedOut)) {
            try await sut.fetchMetadata(of: pageURL)
        }
    }

    @Test func preservesNonMediaFieldsWhenMediaIsDropped() async throws {
        let html = """
        <html><head>
        <meta property="og:title" content="A Page">
        <meta property="og:site_name" content="Example">
        <meta property="og:description" content="A description">
        <meta property="og:type" content="article">
        <meta property="og:locale" content="en_US">
        <meta property="og:image" content="/hero.png">
        </head></html>
        """
        let metadata = try await subject(html: html, mediaIsReachable: false).fetchMetadata(of: pageURL)

        #expect(metadata.imageURL == nil)
        #expect(metadata.title == "A Page")
        #expect(metadata.siteName == "Example")
        #expect(metadata.description == "A description")
        #expect(metadata.type == .article)
        #expect(metadata.locale == "en_US")
        #expect(metadata.iconURL != nil)
    }

    @Test func concurrentFetchesAllSucceed() async throws {
        let sut = subject()

        let titles = try await withThrowingTaskGroup(of: String?.self) { group in
            for index in 0..<32 {
                group.addTask {
                    try await sut.fetchMetadata(of: URL(string: "https://example.com/page/\(index)")!).title
                }
            }
            return try await group.reduce(into: [String?]()) { $0.append($1) }
        }

        #expect(titles.count == 32)
        #expect(titles.allSatisfy { $0 == "A Page" })
    }

    @Test func eachFetchProducesADistinctIdentifier() async throws {
        let sut = subject()

        let first = try await sut.fetchMetadata(of: pageURL)
        let second = try await sut.fetchMetadata(of: pageURL)

        #expect(first.id != second.id)
    }

}
