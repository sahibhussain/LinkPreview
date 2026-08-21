import SwiftSoup

struct MetaTags {

    // Declaration order is the lookup precedence.
    private enum Namespace: CaseIterable {
        case openGraph, twitter, bare, itemProp
    }

    private var values: [Namespace: [String: String]] = [:]

    init(document: Document) {
        guard let metas = try? document.select("meta") else { return }

        for meta in metas.array() {
            guard let rawContent = try? meta.attr("content") else { continue }
            let content = rawContent.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !content.isEmpty else { continue }

            if let property = try? meta.attr("property"), !property.isEmpty {
                insert(content, forKey: property, namespace: namespace(forKey: property))
            }
            if let name = try? meta.attr("name"), !name.isEmpty {
                insert(content, forKey: name, namespace: namespace(forKey: name))
            }
            if let itemProp = try? meta.attr("itemprop"), !itemProp.isEmpty {
                insert(content, forKey: itemProp, namespace: .itemProp)
            }
        }
    }

    func value(for key: String) -> String? {
        let key = key.lowercased()
        for namespace in Namespace.allCases {
            if let value = values[namespace]?[key] { return value }
        }
        return nil
    }

    private func namespace(forKey key: String) -> Namespace {
        let key = key.lowercased()
        if key.hasPrefix("og:") { return .openGraph }
        if key.hasPrefix("twitter:") { return .twitter }
        return .bare
    }

    private mutating func insert(_ content: String, forKey key: String, namespace: Namespace) {
        let key = strippingPrefix(from: key.lowercased(), in: namespace)
        var bucket = values[namespace] ?? [:]
        guard bucket[key] == nil else { return }
        bucket[key] = content
        values[namespace] = bucket
    }

    private func strippingPrefix(from key: String, in namespace: Namespace) -> String {
        switch namespace {
        case .openGraph: return String(key.dropFirst("og:".count))
        case .twitter: return String(key.dropFirst("twitter:".count))
        case .bare, .itemProp: return key
        }
    }

}
