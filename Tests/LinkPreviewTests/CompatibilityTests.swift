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

    @Test func codableRoundTripsThroughTheOriginalWireFormat() async throws {
        let metadata = try await subject().fetchMetadata(of: pageURL)

        let encoded = try JSONEncoder().encode(metadata)
        let decoded = try JSONDecoder().decode(LinkPreviewMetadata.self, from: encoded)

        #expect(decoded.currency == metadata.currency)
        #expect(decoded.id == metadata.id)
        #expect(decoded.title == metadata.title)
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
            fetcher: FailingHTMLFetcher(error: .unsuccessfulStatusCode(404)),
            parser: OpenGraphParser(),
            validator: StubURLValidator(reachable: true)
        )

        let preview: LinkPreviewMetadata? = await withCheckedContinuation { continuation in
            sut.fetchMetadata(of: pageURL) { continuation.resume(returning: $0) }
        }

        #expect(preview == nil)
    }

    @available(*, deprecated)
    @Test func sharedInstanceStillExposesPlaySystemAudio() {
        let play: (SystemSoundID) -> Void = LinkPreview.shared.playSystemAudio
        _ = play
    }

}
