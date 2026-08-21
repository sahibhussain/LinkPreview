import Foundation
import SwiftSoup

public struct OpenGraphParser: MetadataParsing {

    public init() {}

    public func parse(_ html: String, url: URL) throws -> LinkPreviewMetadata {
        guard let document = try? SwiftSoup.parse(html) else {
            throw LinkPreviewError.parsingFailed
        }
        let tags = MetaTags(document: document)

        return LinkPreviewMetadata(
            url: url,
            type: tags.value(for: "type").flatMap(PreviewType.init(rawValue:)) ?? .unknown,
            siteName: tags.value(for: "site_name"),
            title: tags.value(for: "title") ?? title(of: document),
            description: tags.value(for: "description"),
            imageURL: resolve(tags.value(for: "image"), against: url) ?? preloadedImageURL(in: document, against: url),
            videoURL: resolve(tags.value(for: "video"), against: url),
            iconURL: faviconURL(for: url),
            locale: tags.value(for: "locale"),
            price: tags.value(for: "product:price:amount"),
            currency: tags.value(for: "product:price:currency")
        )
    }

    private func title(of document: Document) -> String? {
        guard let title = try? document.title(), !title.isEmpty else { return nil }
        return title
    }

    private func preloadedImageURL(in document: Document, against base: URL) -> URL? {
        guard let links = try? document.select("link[as=image]") else { return nil }
        for link in links.array() {
            if let resolved = resolve(try? link.attr("href"), against: base) { return resolved }
        }
        return nil
    }

    private func resolve(_ value: String?, against base: URL) -> URL? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else { return nil }
        return URL(string: trimmed, relativeTo: base)?.absoluteURL
    }

    private func faviconURL(for url: URL) -> URL? {
        guard let host = url.host else { return nil }
        return URL(string: "https://www.google.com/s2/favicons?domain=\(host)&sz=64")
    }

}
