import Foundation

public struct LinkPreviewMetadata: Codable, Sendable {

    enum CodingKeys: String, CodingKey {
        case id, url, type, siteName, title, description
        case imageURL, videoURL, iconURL, locale, price
        // Pinned to the 1.0.x spelling so previously encoded payloads still decode.
        case currency = "currentcy"
    }

    public let id: UUID
    public let url: URL
    public var type: PreviewType

    public let siteName: String?
    public let title: String?
    public let description: String?

    public var imageURL: URL?
    public var videoURL: URL?
    public var iconURL: URL?

    public let locale: String?

    public let price: String?
    public let currency: String?

    public init(
        id: UUID = UUID(),
        url: URL,
        type: PreviewType,
        siteName: String? = nil,
        title: String? = nil,
        description: String? = nil,
        imageURL: URL? = nil,
        videoURL: URL? = nil,
        iconURL: URL? = nil,
        locale: String? = nil,
        price: String? = nil,
        currency: String? = nil
    ) {
        self.id = id
        self.url = url
        self.type = type
        self.siteName = siteName
        self.title = title
        self.description = description
        self.imageURL = imageURL
        self.videoURL = videoURL
        self.iconURL = iconURL
        self.locale = locale
        self.price = price
        self.currency = currency
    }

}
