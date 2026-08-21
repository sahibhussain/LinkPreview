public enum LinkPreviewError: Error, Equatable, Sendable {

    case invalidResponse
    case unsuccessfulStatusCode(Int)
    case undecodableHTML
    case parsingFailed

}
