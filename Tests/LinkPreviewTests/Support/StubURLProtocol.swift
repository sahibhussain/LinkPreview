import Foundation

final class StubURLProtocol: URLProtocol {

    enum Failure: String {
        case transportError, nonHTTPResponse
    }

    static func url(
        status: Int = 200,
        body: Data = Data(),
        charset: String? = nil,
        expectingMethod: String? = nil,
        failure: Failure? = nil
    ) -> URL {
        var components = URLComponents()
        components.scheme = "stub"
        components.host = "fixture"
        components.path = "/page"

        var items = [URLQueryItem(name: "status", value: String(status))]
        items.append(URLQueryItem(name: "body", value: body.base64EncodedString()))
        if let charset { items.append(URLQueryItem(name: "charset", value: charset)) }
        if let expectingMethod { items.append(URLQueryItem(name: "method", value: expectingMethod)) }
        if let failure { items.append(URLQueryItem(name: "failure", value: failure.rawValue)) }
        components.queryItems = items

        return components.url!
    }

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.scheme == "stub"
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        func query(_ name: String) -> String? {
            components.queryItems?.first { $0.name == name }?.value
        }

        if query("failure") == Failure.transportError.rawValue {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }

        let body = query("body").flatMap { Data(base64Encoded: $0) } ?? Data()

        if query("failure") == Failure.nonHTTPResponse.rawValue {
            let response = URLResponse(url: url, mimeType: "text/html", expectedContentLength: body.count, textEncodingName: nil)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
            return
        }

        // A method expectation is reported as 405 so assertions can flow through the return value
        // instead of through shared mutable state.
        let declaredStatus = Int(query("status") ?? "200") ?? 200
        let status: Int
        if let expected = query("method"), request.httpMethod != expected {
            status = 405
        } else {
            status = declaredStatus
        }

        var headers: [String: String] = [:]
        if let charset = query("charset") {
            headers["Content-Type"] = "text/html; charset=\(charset)"
        } else {
            headers["Content-Type"] = "text/html"
        }

        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

}
