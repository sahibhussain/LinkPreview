import Foundation

public protocol URLValidating: Sendable {
    func isReachable(_ url: URL) async -> Bool
}

public struct HEADRequestValidator: URLValidating {

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func isReachable(_ url: URL) async -> Bool {
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"

        do {
            let (_, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else { return false }
            return (200..<300).contains(httpResponse.statusCode)
        } catch {
            return false
        }
    }

}
