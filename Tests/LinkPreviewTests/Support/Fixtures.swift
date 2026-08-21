import Foundation
import Testing
import LinkPreview

enum Fixture: String, CaseIterable {

    case github, youtube, wikipedia, apple, latin1
    case noMetadata = "no-metadata"

    var sourceURL: URL {
        switch self {
        case .github: URL(string: "https://github.com/scinfu/SwiftSoup")!
        case .youtube: URL(string: "https://www.youtube.com/watch?v=dQw4w9WgXcQ")!
        case .wikipedia: URL(string: "https://en.wikipedia.org/wiki/Open_Graph")!
        case .apple: URL(string: "https://www.apple.com/shop/buy-mac/macbook-air")!
        case .latin1: URL(string: "https://example.com/cafe")!
        case .noMetadata: URL(string: "https://example.com/plain")!
        }
    }

    func data() throws -> Data {
        let url = try #require(
            Bundle.module.url(forResource: rawValue, withExtension: "html", subdirectory: "Fixtures"),
            "missing fixture \(rawValue).html"
        )
        return try Data(contentsOf: url)
    }

    func html() throws -> String {
        let data = try data()
        return try #require(
            String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1),
            "undecodable fixture \(rawValue).html"
        )
    }

    func parsed() throws -> LinkPreviewMetadata {
        try OpenGraphParser().parse(html(), url: sourceURL)
    }

}
