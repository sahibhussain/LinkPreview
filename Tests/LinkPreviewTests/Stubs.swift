import Foundation
import LinkPreview

struct StubHTMLFetcher: HTMLFetching {

    let html: String

    func fetchHTML(from url: URL) async throws -> String { html }

}

struct FailingHTMLFetcher: HTMLFetching {

    let error: LinkPreviewError

    func fetchHTML(from url: URL) async throws -> String { throw error }

}

struct StubURLValidator: URLValidating {

    let reachable: Bool

    func isReachable(_ url: URL) async -> Bool { reachable }

}
