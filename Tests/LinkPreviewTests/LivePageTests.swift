import Foundation
import Testing
import LinkPreview

extension Tag {
    @Tag static var live: Self
}

@Suite(
    .tags(.live),
    .enabled(
        if: ProcessInfo.processInfo.environment["LINKPREVIEW_LIVE_TESTS"] != nil,
        "Opt in with: LINKPREVIEW_LIVE_TESTS=1 swift test"
    )
)
struct LivePageTests {

    @Test(arguments: [
        "https://github.com/scinfu/SwiftSoup",
        "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
        "https://en.wikipedia.org/wiki/Open_Graph",
    ])
    func realPageStillYieldsATitleAndImage(address: String) async throws {
        let url = try #require(URL(string: address))

        let metadata = try await LinkPreview.shared.fetchMetadata(of: url)

        #expect(metadata.title?.isEmpty == false)
        #expect(metadata.imageURL != nil)
        #expect(metadata.iconURL != nil)
    }

    @Test func nonExistentPageThrows() async throws {
        let url = try #require(URL(string: "https://github.com/this-user-does-not-exist-9f3a/nor-this-repo"))

        await #expect(throws: (any Error).self) {
            try await LinkPreview.shared.fetchMetadata(of: url)
        }
    }

}
