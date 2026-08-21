import Foundation
import LinkPreview

struct StubHTMLFetcher: HTMLFetching {

    let html: String

    func fetchHTML(from url: URL) async throws -> String { html }

}

struct FailingHTMLFetcher: HTMLFetching {

    let error: any Error

    func fetchHTML(from url: URL) async throws -> String { throw error }

}

struct StubURLValidator: URLValidating {

    let reachable: Bool

    func isReachable(_ url: URL) async -> Bool { reachable }

}

actor SpyURLValidator: URLValidating {

    private let reachable: Bool
    private var checked: [URL] = []

    init(reachable: Bool) {
        self.reachable = reachable
    }

    func isReachable(_ url: URL) async -> Bool {
        checked.append(url)
        return reachable
    }

    var checkedURLs: [URL] { checked }

}
