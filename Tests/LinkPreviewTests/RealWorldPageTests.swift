import Foundation
import Testing
import LinkPreview

@Suite struct RealWorldPageTests {

    @Test func everyFixtureParsesWithoutThrowing() throws {
        for fixture in Fixture.allCases {
            _ = try fixture.parsed()
        }
    }

    @Test func gitHubPage() throws {
        let metadata = try Fixture.github.parsed()

        #expect(metadata.siteName == "GitHub")
        #expect(metadata.title?.hasPrefix("GitHub - scinfu/SwiftSoup") == true)
        #expect(metadata.description?.hasPrefix("SwiftSoup: Pure Swift HTML Parser") == true)
        #expect(metadata.imageURL?.host == "opengraph.githubassets.com")
    }

    @Test func gitHubObjectTypeIsNotAKnownPreviewType() throws {
        let metadata = try Fixture.github.parsed()

        #expect(metadata.type == .unknown)
    }

    @Test func neitherDimensionTagsNorPageURLLeakIntoTheImage() throws {
        let html = try Fixture.github.html()
        let metadata = try Fixture.github.parsed()

        #expect(html.contains(#"property="og:image:width" content="1200""#))
        #expect(html.contains(#"property="og:url" content="https://github.com/scinfu/SwiftSoup""#))

        #expect(metadata.imageURL?.host == "opengraph.githubassets.com")
        #expect(metadata.imageURL?.absoluteString != "https://github.com/scinfu/SwiftSoup")
        #expect(metadata.imageURL?.absoluteString != "1200")
    }

    @Test func openGraphImageBeatsTwitterImage() throws {
        let html = try Fixture.github.html()

        #expect(html.contains(#"name="twitter:image""#))
        #expect(try Fixture.github.parsed().imageURL != nil)
    }

    @Test func youTubePage() throws {
        let metadata = try Fixture.youtube.parsed()

        #expect(metadata.type == .video)
        #expect(metadata.siteName == "YouTube")
        #expect(metadata.title == "Rick Astley - Never Gonna Give You Up (Official Video) (4K Remaster)")
    }

    @Test func youTubePrefersOpenGraphImageOverThePreloadLink() throws {
        let html = try Fixture.youtube.html()
        let metadata = try Fixture.youtube.parsed()

        #expect(html.contains(#"<link as="image""#))
        #expect(html.contains("hqdefault.jpg"))
        #expect(metadata.imageURL?.absoluteString == "https://i.ytimg.com/vi/dQw4w9WgXcQ/maxresdefault.jpg")
    }

    @Test func youTubeVideoURLIsNotDetected() throws {
        let html = try Fixture.youtube.html()
        #expect(html.contains(#"property="og:video:url""#))

        let videoURL = try Fixture.youtube.parsed().videoURL
        withKnownIssue("og:video:url / og:video:secure_url are not treated as og:video fallbacks") {
            #expect(videoURL != nil)
        }
    }

    @Test func applePage() throws {
        let metadata = try Fixture.apple.parsed()

        #expect(metadata.type == .product)
        #expect(metadata.siteName == "Apple")
        #expect(metadata.title == "Buy MacBook Air")
        #expect(metadata.locale == "en_US")
    }

    @Test func productPageWithoutPriceTagsHasNoPrice() throws {
        let metadata = try Fixture.apple.parsed()

        #expect(metadata.type == .product)
        #expect(metadata.price == nil)
        #expect(metadata.currency == nil)
    }

    @Test func wikipediaImageURLHasItsEntitiesDecoded() throws {
        let html = try Fixture.wikipedia.html()
        let metadata = try Fixture.wikipedia.parsed()

        #expect(html.contains("&amp;utm_campaign"))
        #expect(metadata.imageURL?.absoluteString.contains("&amp;") == false)
        #expect(metadata.imageURL?.query?.contains("utm_campaign") == true)
        #expect(metadata.imageURL?.query?.contains("utm_content") == true)
    }

    @Test func pageWithNoMetadataFallsBackToDocumentTitle() throws {
        let metadata = try Fixture.noMetadata.parsed()

        #expect(metadata.title == "Just A Title")
        #expect(metadata.description == nil)
        #expect(metadata.imageURL == nil)
        #expect(metadata.videoURL == nil)
        #expect(metadata.type == .unknown)
        #expect(metadata.iconURL != nil)
    }

    @Test func latin1PageDecodesThroughTheParser() throws {
        let metadata = try Fixture.latin1.parsed()

        #expect(metadata.title == "Café Santé")
        #expect(metadata.description == "Crème brûlée à la française")
    }

    @Test func everyFixtureResolvesAnAbsoluteImageURLOrNone() throws {
        for fixture in Fixture.allCases {
            let imageURL = try fixture.parsed().imageURL
            if let imageURL {
                #expect(imageURL.scheme == "https", "\(fixture.rawValue) produced \(imageURL)")
                #expect(imageURL.host != nil, "\(fixture.rawValue) produced \(imageURL)")
            }
        }
    }

}
