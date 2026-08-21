import AudioToolbox
import Foundation
import Testing
import LinkPreview

private let pageURL = URL(string: "https://example.com/page")!

private let pageHTML = """
<html><head>
<meta property="og:title" content="A Page">
<meta property="product:price:amount" content="49.99">
<meta property="product:price:currency" content="USD">
</head></html>
"""

private func subject() -> LinkPreview {
    LinkPreview(
        fetcher: StubHTMLFetcher(html: pageHTML),
        parser: OpenGraphParser(),
        validator: StubURLValidator(reachable: true)
    )
}

@Suite struct CompatibilityTests {

    @available(*, deprecated)
    @Test func legacyTypeNameAndCurrencyKeyStillDecode() throws {
        let json = Data("""
        {"id":"E621E1F8-C36C-495A-93FC-0C247A3E6E5F","url":"https://example.com/page",
         "type":"website","title":"A Page","currentcy":"USD","price":"49.99"}
        """.utf8)

        let decoded: LinkPreviewModal = try JSONDecoder().decode(LinkPreviewModal.self, from: json)

        #expect(decoded.title == "A Page")
        #expect(decoded.currentcy == "USD")
        #expect(decoded.currency == "USD")
    }

    @Test func encodedPayloadKeepsTheOriginalCurrencyKey() async throws {
        let metadata = try await subject().fetchMetadata(of: pageURL)

        let encoded = try JSONEncoder().encode(metadata)
        let object = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])

        #expect(object["currentcy"] as? String == "USD")
        #expect(object["currency"] == nil)
    }

    @Test func codableRoundTripPreservesEveryField() throws {
        let original = LinkPreviewMetadata(
            url: URL(string: "https://example.com/page")!,
            type: .album,
            siteName: "Example",
            title: "A Page",
            description: "A description",
            imageURL: URL(string: "https://cdn.example.com/hero.png"),
            videoURL: URL(string: "https://cdn.example.com/clip.mp4"),
            iconURL: URL(string: "https://example.com/favicon.ico"),
            locale: "en_GB",
            price: "49.99",
            currency: "USD"
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let encoded = try encoder.encode(original)
        let decoded = try JSONDecoder().decode(LinkPreviewMetadata.self, from: encoded)

        let reEncoded = try encoder.encode(decoded)
        #expect(reEncoded == encoded)
        #expect(decoded.id == original.id)
        #expect(decoded.url == original.url)
        #expect(decoded.type == original.type)
        #expect(decoded.siteName == original.siteName)
        #expect(decoded.title == original.title)
        #expect(decoded.description == original.description)
        #expect(decoded.imageURL == original.imageURL)
        #expect(decoded.videoURL == original.videoURL)
        #expect(decoded.iconURL == original.iconURL)
        #expect(decoded.locale == original.locale)
        #expect(decoded.price == original.price)
        #expect(decoded.currency == original.currency)
    }

    @Test func encodedPayloadUsesExactlyTheOriginalKeySet() throws {
        let metadata = LinkPreviewMetadata(
            url: URL(string: "https://example.com/page")!,
            type: .website,
            siteName: "Example",
            title: "A Page",
            description: "A description",
            imageURL: URL(string: "https://cdn.example.com/hero.png"),
            videoURL: URL(string: "https://cdn.example.com/clip.mp4"),
            iconURL: URL(string: "https://example.com/favicon.ico"),
            locale: "en_GB",
            price: "49.99",
            currency: "USD"
        )

        let encoded = try JSONEncoder().encode(metadata)
        let object = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])

        #expect(Set(object.keys) == [
            "id", "url", "type", "siteName", "title", "description",
            "imageURL", "videoURL", "iconURL", "locale", "price", "currentcy",
        ])
    }

    @Test func completionHandlerKeepsItsOptionalSignature() async {
        let sut = subject()

        let preview: LinkPreviewMetadata? = await withCheckedContinuation { continuation in
            sut.fetchMetadata(of: pageURL) { continuation.resume(returning: $0) }
        }

        #expect(preview?.title == "A Page")
    }

    @Test func completionHandlerReportsFailureAsNil() async {
        let sut = LinkPreview(
            fetcher: FailingHTMLFetcher(error: LinkPreviewError.unsuccessfulStatusCode(404)),
            parser: OpenGraphParser(),
            validator: StubURLValidator(reachable: true)
        )

        let preview: LinkPreviewMetadata? = await withCheckedContinuation { continuation in
            sut.fetchMetadata(of: pageURL) { continuation.resume(returning: $0) }
        }

        #expect(preview == nil)
    }

    @available(*, deprecated)
    @Test func playSystemAudioStillForwardsToAudioToolbox() {
        // Sound id 0 is not a real system sound, so this exercises the call without audible output.
        LinkPreview.shared.playSystemAudio(SystemSoundID(0))
    }

}
