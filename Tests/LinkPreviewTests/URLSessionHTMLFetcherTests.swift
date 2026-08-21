import Foundation
import Testing
import LinkPreview

private func fetcher() -> URLSessionHTMLFetcher {
    URLSessionHTMLFetcher(session: StubURLProtocol.session())
}

@Suite struct URLSessionHTMLFetcherTests {

    @Test func returnsBodyOnSuccess() async throws {
        let url = StubURLProtocol.url(status: 200, body: Data("<html><title>Hi</title></html>".utf8), charset: "utf-8")

        let html = try await fetcher().fetchHTML(from: url)

        #expect(html == "<html><title>Hi</title></html>")
    }

    @Test(arguments: [200, 201, 204, 299])
    func acceptsAllSuccessStatusCodes(status: Int) async throws {
        let url = StubURLProtocol.url(status: status, body: Data("<html></html>".utf8))

        let html = try await fetcher().fetchHTML(from: url)

        #expect(html == "<html></html>")
    }

    @Test(arguments: [199, 300, 301, 400, 404, 418, 500, 503])
    func rejectsNonSuccessStatusCodes(status: Int) async throws {
        let url = StubURLProtocol.url(status: status, body: Data("<html></html>".utf8))

        await #expect(throws: LinkPreviewError.unsuccessfulStatusCode(status)) {
            try await fetcher().fetchHTML(from: url)
        }
    }

    @Test func rejectsNonHTTPResponse() async {
        let url = StubURLProtocol.url(body: Data("<html></html>".utf8), failure: .nonHTTPResponse)

        await #expect(throws: LinkPreviewError.invalidResponse) {
            try await fetcher().fetchHTML(from: url)
        }
    }

    @Test func propagatesTransportErrorsUnwrapped() async throws {
        let url = StubURLProtocol.url(failure: .transportError)

        do {
            _ = try await fetcher().fetchHTML(from: url)
            Issue.record("expected a transport error")
        } catch let error as URLError {
            #expect(error.code == .notConnectedToInternet)
        }
    }

    @Test func honoursDeclaredLatin1Charset() async throws {
        let body = try #require("<html><title>Café</title></html>".data(using: .isoLatin1))
        let url = StubURLProtocol.url(body: body, charset: "iso-8859-1")

        let html = try await fetcher().fetchHTML(from: url)

        #expect(html.contains("Café"))
    }

    @Test func fallsBackToLatin1WhenNoCharsetIsDeclared() async throws {
        let body = try #require("<html><title>Café</title></html>".data(using: .isoLatin1))
        let url = StubURLProtocol.url(body: body)

        let html = try await fetcher().fetchHTML(from: url)

        #expect(html.contains("Café"))
    }

    @Test func fallsBackToUTF8WhenDeclaredCharsetIsUnknown() async throws {
        let body = Data("<html><title>Café ☕️</title></html>".utf8)
        let url = StubURLProtocol.url(body: body, charset: "x-not-a-real-charset")

        let html = try await fetcher().fetchHTML(from: url)

        #expect(html.contains("Café ☕️"))
    }

    @Test func decodesUTF8BodyMislabelledAsLatin1WithoutThrowing() async throws {
        let body = Data("<html><title>Café</title></html>".utf8)
        let url = StubURLProtocol.url(body: body, charset: "iso-8859-1")

        let html = try await fetcher().fetchHTML(from: url)

        #expect(html.contains("title"))
    }

    @Test func acceptsEmptyBody() async throws {
        let url = StubURLProtocol.url(body: Data())

        let html = try await fetcher().fetchHTML(from: url)

        #expect(html.isEmpty)
    }

    @Test func decodesEveryLatin1BytePatternRatherThanThrowing() async throws {
        let body = Data((0...255).map { UInt8($0) })
        let url = StubURLProtocol.url(body: body)

        let html = try await fetcher().fetchHTML(from: url)

        #expect(html.isEmpty == false)
    }

}
