import Foundation
import Testing
import LinkPreview

private let pageURL = URL(string: "https://example.com/page")!

private func title(from tags: String) throws -> String? {
    try OpenGraphParser().parse("<html><head>\(tags)</head></html>", url: pageURL).title
}

@Suite struct PrecedenceTests {

    @Test func openGraphBeatsEveryOtherNamespace() throws {
        let title = try title(from: """
        <meta itemprop="title" content="itemprop">
        <meta name="title" content="bare">
        <meta name="twitter:title" content="twitter">
        <meta property="og:title" content="og">
        """)

        #expect(title == "og")
    }

    @Test func twitterBeatsBareAndItemProp() throws {
        let title = try title(from: """
        <meta itemprop="title" content="itemprop">
        <meta name="title" content="bare">
        <meta name="twitter:title" content="twitter">
        """)

        #expect(title == "twitter")
    }

    @Test func bareBeatsItemProp() throws {
        let title = try title(from: """
        <meta itemprop="title" content="itemprop">
        <meta name="title" content="bare">
        """)

        #expect(title == "bare")
    }

    @Test func itemPropIsUsedWhenItIsTheOnlySource() throws {
        let title = try title(from: #"<meta itemprop="title" content="itemprop">"#)

        #expect(title == "itemprop")
    }

    @Test func documentTitleIsTheLastResort() throws {
        let parsed = try OpenGraphParser().parse(
            "<html><head><title>document</title><meta itemprop=\"title\" content=\"itemprop\"></head></html>",
            url: pageURL
        )

        #expect(parsed.title == "itemprop")
    }

    @Test func precedenceIsIndependentOfDocumentOrder() throws {
        let ogFirst = try title(from: """
        <meta property="og:title" content="og">
        <meta name="twitter:title" content="twitter">
        """)
        let ogLast = try title(from: """
        <meta name="twitter:title" content="twitter">
        <meta property="og:title" content="og">
        """)

        #expect(ogFirst == "og")
        #expect(ogLast == "og")
    }

    @Test func namespaceKeysAreCaseInsensitive() throws {
        let title = try title(from: #"<meta property="OG:TITLE" content="og">"#)

        #expect(title == "og")
    }

    @Test func propertyAndNameOnTheSameTagAreBothIndexed() throws {
        let parsed = try OpenGraphParser().parse(
            #"<html><head><meta property="og:title" name="description" content="shared"></head></html>"#,
            url: pageURL
        )

        #expect(parsed.title == "shared")
        #expect(parsed.description == "shared")
    }

    @Test func prefixedSubKeysDoNotSatisfyTheirParentKey() throws {
        let parsed = try OpenGraphParser().parse("""
        <html><head>
        <meta property="og:image:width" content="1200">
        <meta property="og:image:alt" content="alt text">
        </head></html>
        """, url: pageURL)

        #expect(parsed.imageURL == nil)
    }

}
