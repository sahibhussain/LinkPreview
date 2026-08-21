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
            fetcher: FailingHTMLFetcher(error: .unsuccessfulStatusCode(404)),
            parser: OpenGraphParser(),
            validator: StubURLValidator(reachable: true)
        )

        await #expect(throws: LinkPreviewError.unsuccessfulStatusCode(404)) {
            try await sut.fetchMetadata(of: pageURL)
        }
    }

    @Test func appliesTheStatusCheckOnTheCompletionPath() async {
        let sut = LinkPreview(
            fetcher: FailingHTMLFetcher(error: .unsuccessfulStatusCode(500)),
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

}
