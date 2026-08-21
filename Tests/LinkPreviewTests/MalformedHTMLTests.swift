import Foundation
import Testing
import LinkPreview

private let pageURL = URL(string: "https://example.com/page")!

private func parse(_ html: String) throws -> LinkPreviewMetadata {
    try OpenGraphParser().parse(html, url: pageURL)
}

@Suite struct MalformedHTMLTests {

    @Test(arguments: [
        "",
        "   ",
        "not html at all",
        "<html",
        "<html><head><meta",
        "<<<>>>",
        "{\"json\": true}",
        "<html><head><title>unclosed",
        "<html><body><p>no head</p></body></html>",
    ])
    func survivesMalformedInput(html: String) throws {
        let metadata = try parse(html)

        #expect(metadata.url == pageURL)
    }

    @Test func metaWithContentButNoKeyIsIgnored() throws {
        let metadata = try parse(#"<html><head><title>t</title><meta content="orphan"></head></html>"#)

        #expect(metadata.title == "t")
        #expect(metadata.description == nil)
    }

    @Test func metaWithKeyButNoContentIsIgnored() throws {
        let metadata = try parse(#"<html><head><title>t</title><meta property="og:title"></head></html>"#)

        #expect(metadata.title == "t")
    }

    @Test func emptyDocumentTitleIsNotUsed() throws {
        let metadata = try parse("<html><head><title></title></head></html>")

        #expect(metadata.title == nil)
    }

    @Test func unparseableImageValueYieldsNoImage() throws {
        let metadata = try parse(#"<html><head><meta property="og:image" content="   "></head></html>"#)

        #expect(metadata.imageURL == nil)
    }

    @Test func urlWithoutHostYieldsNoIcon() throws {
        let metadata = try OpenGraphParser().parse("<html></html>", url: URL(string: "file:///tmp/page.html")!)

        #expect(metadata.iconURL == nil)
    }

    @Test func duplicateTitleTagsUseTheFirst() throws {
        let metadata = try parse("<html><head><title>first</title><title>second</title></head></html>")

        #expect(metadata.title == "first")
    }

    @Test func handlesLargeDocument() throws {
        let filler = String(repeating: #"<meta name="filler" content="x">"#, count: 20_000)
        let metadata = try parse("<html><head><meta property=\"og:title\" content=\"needle\">\(filler)</head></html>")

        #expect(metadata.title == "needle")
    }

}
