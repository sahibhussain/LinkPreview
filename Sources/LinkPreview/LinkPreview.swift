// The Swift Programming Language
// https://docs.swift.org/swift-book

import Foundation
import AudioToolbox
import SwiftSoup

public enum PreviewType: String, Codable, Sendable {
    
    case product, website, article, book, profile, unknown
    
    case movie = "video.movie"
    case tvShow = "video.tv_show"
    case video = "video.other"
    
    case song = "music.song"
    case album = "music.album"
    case playlist = "music.playlist"
    case radioStation = "music.radio_station"
    
}

public struct LinkPreviewModal: Codable, Sendable {
    
    public let id: UUID
    public let url: URL
    public var type: PreviewType
    
    public let siteName: String?
    public let title: String?
    public let description: String?
    
    public let imageURL: URL?
    public let videoURL: URL?
    
    public let locale: String?
    
    public let price: String?
    public let currentcy: String?
    
    init(_ url: URL, type: PreviewType, siteName: String?, title: String?, description: String?, imageURL: URL?, videoURL: URL?, locale: String?, price: String?, currentcy: String?) {
        self.id = UUID()
        self.url = url
        self.type = type
        self.siteName = siteName
        self.title = title
        self.description = description
        self.imageURL = imageURL
        self.videoURL = videoURL
        self.locale = locale
        self.price = price
        self.currentcy = currentcy
    }
    
}

public final class LinkPreview: Sendable {
    
    public static let shared = LinkPreview()
    private init() {}
    
    private enum ResultError: Swift.Error {
        case parsingError, responseError
    }
    
    public func playSystemAudio(_ id: SystemSoundID) {
        AudioServicesPlaySystemSound(id)
    }
    
    public func fetchMetadata(of url: URL) async throws -> LinkPreviewModal {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw ResultError.responseError
        }
        guard let htmlString = String(data: data, encoding: .utf8),
              let preview = LinkPreview.parse(htmlString, url: url) else {
            throw ResultError.parsingError
        }
        return preview
    }
    
    public func fetchMetadata(of url: URL, completion: @escaping @Sendable (LinkPreviewModal?) -> Void) {
        DispatchQueue.global(qos: .background)
            .async { [completion] in
                URLSession.shared.dataTask(with: .init(url: url)) { data, response, error in
                    guard let data,
                          let htmlString = String(data: data, encoding: .utf8),
                          let preview = LinkPreview.parse(htmlString, url: url) else { completion(nil); return }
                    completion(preview)
                }.resume()
            }
    }
    
    private static func parse(_ html: String, url: URL) -> LinkPreviewModal? {
        
        guard let doc = try? SwiftSoup.parse(html), let metas = try? doc.select("meta") else { return nil }
        
        var type: PreviewType = .unknown
        
        var siteName: String? = nil
        var title = try? doc.title()
        var description: String? = nil
        
        var imageURL: URL? = nil
        var videoURL: URL? = nil
        
        var locale: String? = nil
        
        var price: String? = nil
        var currency: String? = nil
        
        for meta in metas.array() {
            
            let propertyName = try? meta.attr("property")
            let content = try? meta.attr("content")
            let prop = try? meta.attr("itemprop")
            let metaName = try? meta.attr("name")
            
            // MARK: type
            if let propertyName, let content, (propertyName == "type" || propertyName == "og:type" || propertyName == "twitter:type") {
                type = .init(rawValue: content) ?? .unknown
            }
            
            if let metaName, let content, (metaName == "type" || metaName == "og:type" || metaName == "twitter:type") {
                title = content
            }
            
            // MARK: site name
            if let propertyName, let content, (propertyName == "site_name" || propertyName == "og:site_name" || propertyName == "twitter:site_name") {
                siteName = content
            }
            
            if let metaName, let content, (metaName == "site_name" || metaName == "twitter:site_name" || metaName == "og:site_name") {
                title = content
            }
            
            // MARK: title
            if let propertyName, let content, (propertyName == "og:title" || propertyName == "twitter:title") {
                title = content
            }
            
            if let metaName, let content, (metaName == "title" || metaName == "twitter:title" || metaName == "og:title") {
                title = content
            }
            
            // MARK: description
            if let propertyName, let content, (propertyName == "description" || propertyName == "og:description" || propertyName == "twitter:description") {
                description = content
            }
            
            if let metaName, let content, (metaName == "description" || metaName == "twitter:description" || metaName == "og:description") {
                description = content
            }
            
            // MARK: imageURL
            if let prop, let content, prop == "image", let host = url.host  {
                if let url = URL(string: content), content.hasPrefix("https://") {
                    imageURL = url
                } else {
                    imageURL = URL(string: "https://" + host + content )
                }
            }
            
            if let propertyName, let content, (propertyName == "image" || propertyName == "og:image" || propertyName == "twitter:image") {
                imageURL = URL(string: content)
            }
            
            // MARK: videoIRL
            if let propertyName, let content, (propertyName == "video" || propertyName == "og:video" || propertyName == "twitter:video") {
                videoURL = URL(string: content)
            }
            
            // MARK: locale
            if let propertyName, let content, (propertyName == "locale" || propertyName == "og:locale" || propertyName == "twitter:locale") {
                locale = content
            }
            
            // MARK: price
            if let propertyName, let content, propertyName == "product:price:amount" {
                price = content
            }
            
            // MARK: currency
            if let propertyName, let content, propertyName == "product:price:currency" {
                currency = content
            }
            
            
        }
        
        // youtube image
        if let linkTags = try? doc.select("link") {
            for link in linkTags {
                let asName = try? link.attr("as")
                let href = try? link.attr("href")
                if let asName, let href, asName == "image" {
                    imageURL = URL(string: href)
                }
            }
        }
        
        return .init(url, type: type, siteName: siteName, title: title, description: description, imageURL: imageURL, videoURL: videoURL, locale: locale, price: price, currentcy: currency)
        
    }
    
}
