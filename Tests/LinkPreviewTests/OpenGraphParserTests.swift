import Foundation
import Testing
@testable import LinkPreview

private let pageURL = URL(string: "https://example.com/store/item")!

private func parse(_ html: String, url: URL = pageURL) throws -> LinkPreviewMetadata {
    try OpenGraphParser().parse(html, url: url)
}

@Suite struct OpenGraphParserTests {

    @Test func openGraphWinsOverTwitterAndBareName() throws {
        let metadata = try parse("""
        <html><head>
        <meta name="title" content="bare">
        <meta name="twitter:title" content="twitter">
        <meta property="og:title" content="open graph">
        <meta name="description" content="bare description">
        <meta property="twitter:description" content="twitter description">
        </head></html>
        """)

        #expect(metadata.title == "open graph")
        #expect(metadata.description == "twitter description")
    }

    @Test func fallsBackToDocumentTitleWhenNoMetaTitle() throws {
        let metadata = try parse("<html><head><title>Document Title</title></head></html>")

        #expect(metadata.title == "Document Title")
    }

    @Test func typeAndSiteNameComeFromTheirOwnTags() throws {
        let metadata = try parse("""
        <html><head><title>Document Title</title>
        <meta property="og:type" content="video.tv_show">
        <meta property="og:site_name" content="Example Network">
        </head></html>
        """)

        #expect(metadata.type == .tvShow)
        #expect(metadata.siteName == "Example Network")
        #expect(metadata.title == "Document Title")
    }

    @Test func unrecognisedTypeBecomesUnknown() throws {
        let metadata = try parse(#"<html><head><meta property="og:type" content="nonsense"></head></html>"#)

        #expect(metadata.type == .unknown)
    }

    @Test(arguments: [
        ("/images/hero.png", "https://example.com/images/hero.png"),
        ("hero.png", "https://example.com/store/hero.png"),
        ("//cdn.example.com/hero.png", "https://cdn.example.com/hero.png"),
        ("https://cdn.example.com/hero.png", "https://cdn.example.com/hero.png"),
    ])
    func resolvesImageURLAgainstPageURL(content: String, expected: String) throws {
        let metadata = try parse(#"<html><head><meta property="og:image" content="\#(content)"></head></html>"#)

        #expect(metadata.imageURL == URL(string: expected))
    }

    @Test func resolvesItemPropImageAgainstPageURL() throws {
        let metadata = try parse(#"<html><head><meta itemprop="image" content="/thumb.jpg"></head></html>"#)

        #expect(metadata.imageURL == URL(string: "https://example.com/thumb.jpg"))
    }

    @Test func preloadedImageLinkIsOnlyAFallback() throws {
        let withBoth = try parse("""
        <html><head>
        <meta property="og:image" content="/og.png">
        <link rel="preload" as="image" href="/preload.png">
        </head></html>
        """)
        let withLinkOnly = try parse(#"<html><head><link rel="preload" as="image" href="/preload.png"></head></html>"#)

        #expect(withBoth.imageURL == URL(string: "https://example.com/og.png"))
        #expect(withLinkOnly.imageURL == URL(string: "https://example.com/preload.png"))
    }

    @Test func readsPriceLocaleAndCurrency() throws {
        let metadata = try parse("""
        <html><head>
        <meta property="product:price:amount" content="49.99">
        <meta property="product:price:currency" content="USD">
        <meta property="og:locale" content="en_GB">
        </head></html>
        """)

        #expect(metadata.price == "49.99")
        #expect(metadata.currency == "USD")
        #expect(metadata.locale == "en_GB")
    }

    @Test func firstTagWinsWithinTheSameNamespace() throws {
        let metadata = try parse("""
        <html><head>
        <meta property="og:image" content="/first.png">
        <meta property="og:image" content="/second.png">
        </head></html>
        """)

        #expect(metadata.imageURL == URL(string: "https://example.com/first.png"))
    }

    @Test func emptyContentIsIgnored() throws {
        let metadata = try parse("""
        <html><head><title>Document Title</title>
        <meta property="og:title" content="">
        <meta property="og:description" content="">
        </head></html>
        """)

        #expect(metadata.title == "Document Title")
        #expect(metadata.description == nil)
    }

    @Test func iconURLIsDerivedFromHost() throws {
        let metadata = try parse("<html></html>")

        #expect(metadata.iconURL == URL(string: "https://www.google.com/s2/favicons?domain=example.com&sz=64"))
    }

}
