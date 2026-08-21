import Foundation

public protocol MetadataParsing: Sendable {
    func parse(_ html: String, url: URL) throws -> LinkPreviewMetadata
}
