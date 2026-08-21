# LinkPreview

[![Swift](https://img.shields.io/badge/Swift-6.2%2B-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/Platforms-iOS%20%7C%20macOS%20%7C%20tvOS%20%7C%20watchOS-blue.svg)](#requirements)
[![SPM](https://img.shields.io/badge/Swift%20Package%20Manager-compatible-brightgreen.svg)](#installation)
[![License](https://img.shields.io/badge/License-MIT-lightgrey.svg)](LICENSE)

Turn a URL into a rich link preview — title, description, image, video, favicon, price — by
reading the Open Graph, Twitter Card and microdata tags a page already publishes.

```swift
let preview = try await LinkPreview.shared.fetchMetadata(of: url)

preview.title       // "Rick Astley - Never Gonna Give You Up (Official Video)"
preview.siteName    // "YouTube"
preview.imageURL    // https://i.ytimg.com/vi/dQw4w9WgXcQ/maxresdefault.jpg
preview.type        // .video
```

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [What gets extracted](#what-gets-extracted)
- [Tag precedence](#tag-precedence)
- [Error handling](#error-handling)
- [Architecture](#architecture)
- [Customisation and testing](#customisation-and-testing)
- [Behaviour worth knowing](#behaviour-worth-knowing)
- [Known limitations](#known-limitations)
- [Testing the package](#testing-the-package)
- [Upgrading from 1.0.2](#upgrading-from-102)
- [Contributing](#contributing)
- [License](#license)

## Features

- **Open Graph, Twitter Cards and microdata** read from one pass over the document, with a
  defined precedence order rather than last-tag-wins.
- **Structured concurrency throughout.** `async`/`await` first, with a completion-handler
  entry point for older call sites. Every public type is `Sendable`.
- **Media URLs are verified before you get them.** Image and video URLs are checked with
  concurrent `HEAD` requests, so a preview never hands you a link that 404s.
- **Relative and protocol-relative URLs resolve** against the page URL, including
  `/hero.png`, `hero.png` and `//cdn.example.com/hero.png`.
- **Charset-aware decoding** honours the response's declared encoding and falls back
  through UTF-8 to ISO-8859-1, so non-UTF-8 pages still parse.
- **Injectable networking and parsing.** The fetcher, parser and URL validator are
  protocols, so you can swap your own session, cache or parser — and test without a network.
- **No `@unchecked Sendable`, no locks.** Shared state is handled by the concurrency model.

## Requirements

| | Minimum |
|---|---|
| Swift | 6.2 (`swift-tools-version: 6.2`) |
| iOS | 13.0 |
| macOS | 10.15 |
| tvOS | 13.0 |
| watchOS | 6.0 |

The `async` API back-deploys to these targets, so you do not need iOS 15 / macOS 12 to use it.

The only dependency is [SwiftSoup](https://github.com/scinfu/SwiftSoup) (pinned to 2.11.2)
for HTML parsing.

## Installation

### Swift Package Manager

Add the package to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/sahibhussain/LinkPreview.git", from: "1.0.3")
]
```

Then add it to your target:

```swift
.target(name: "MyApp", dependencies: ["LinkPreview"])
```

### Xcode

**File → Add Package Dependencies…**, enter `https://github.com/sahibhussain/LinkPreview.git`,
and choose **Up to Next Major Version** from `1.0.3`.

> `1.0.3` is the first release with the layered architecture and the renamed types. Code
> written against `1.0.2` and earlier still compiles unchanged — see
> [Upgrading from 1.0.2](#upgrading-from-102).

## Usage

### Async

```swift
import LinkPreview

let url = URL(string: "https://github.com/scinfu/SwiftSoup")!
let preview = try await LinkPreview.shared.fetchMetadata(of: url)

print(preview.title ?? "")
print(preview.description ?? "")
```

### SwiftUI

```swift
import SwiftUI
import LinkPreview

struct PreviewCard: View {

    let url: URL
    @State private var preview: LinkPreviewMetadata?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let imageURL = preview?.imageURL {
                AsyncImage(url: imageURL) { $0.resizable().scaledToFill() }
                    placeholder: { Color.secondary.opacity(0.1) }
                    .frame(height: 160)
                    .clipped()
            }

            if let siteName = preview?.siteName {
                Label {
                    Text(siteName)
                } icon: {
                    AsyncImage(url: preview?.iconURL).frame(width: 16, height: 16)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Text(preview?.title ?? url.host ?? "").font(.headline).lineLimit(2)
            Text(preview?.description ?? "").font(.subheadline).lineLimit(3)
        }
        .task {
            preview = try? await LinkPreview.shared.fetchMetadata(of: url)
        }
    }
}
```

### Completion handler

```swift
LinkPreview.shared.fetchMetadata(of: url) { preview in
    guard let preview else { return }   // nil on any failure
    print(preview.title ?? "")
}
```

This is a thin wrapper over the async path. It reports every failure as `nil` — use the
async API when you need to know *why* a fetch failed.

## What gets extracted

`LinkPreviewMetadata` is a `Codable`, `Sendable` value type.

| Property | Type | Read from |
|---|---|---|
| `id` | `UUID` | Generated per fetch |
| `url` | `URL` | The URL you passed in |
| `type` | `PreviewType` | `og:type` — unrecognised values become `.unknown` |
| `siteName` | `String?` | `og:site_name` |
| `title` | `String?` | `og:title`, falling back to `<title>` |
| `description` | `String?` | `og:description` / `description` |
| `imageURL` | `URL?` | `og:image`, falling back to `<link as="image">` |
| `videoURL` | `URL?` | `og:video` |
| `iconURL` | `URL?` | Google's favicon service, derived from the host |
| `locale` | `String?` | `og:locale` |
| `price` | `String?` | `product:price:amount` |
| `currency` | `String?` | `product:price:currency` |

`PreviewType` covers `.product`, `.website`, `.article`, `.book`, `.profile`, `.movie`,
`.tvShow`, `.video`, `.song`, `.album`, `.playlist`, `.radioStation` and `.unknown`.

## Tag precedence

Pages routinely declare the same value several times. Every tag is indexed by namespace and
resolved in a fixed order, independent of where the tags appear in the document:

```
og:*  →  twitter:*  →  bare name/property  →  itemprop  →  <title> (title only)
```

Within a single namespace the **first** occurrence wins, matching how Open Graph treats
repeated properties. Sub-keys never satisfy their parent — `og:image:width` will not be
mistaken for `og:image`. Whitespace-only content is ignored, and keys are case-insensitive.

## Error handling

The async API throws `LinkPreviewError`:

```swift
public enum LinkPreviewError: Error, Equatable, Sendable {
    case invalidResponse             // response was not HTTP
    case unsuccessfulStatusCode(Int) // status outside 200...299
    case undecodableHTML             // body could not be decoded
    case parsingFailed               // HTML could not be parsed
}
```

Transport failures are **not** wrapped — `URLError` propagates unchanged, so you can inspect
`.notConnectedToInternet`, `.timedOut` and friends directly:

```swift
do {
    let preview = try await LinkPreview.shared.fetchMetadata(of: url)
} catch let error as LinkPreviewError {
    print("preview failed: \(error)")
} catch let error as URLError where error.code == .notConnectedToInternet {
    print("offline")
}
```

## Architecture

Four layers, dependencies pointing inward. `LinkPreview` composes three collaborators and
owns no parsing or networking logic itself.

```
Sources/LinkPreview/
├── LinkPreview.swift            Facade: fetch → parse → validate media
├── Models/
│   ├── LinkPreviewMetadata.swift
│   ├── PreviewType.swift
│   └── LinkPreviewError.swift
├── Networking/
│   ├── HTMLFetching.swift       Protocol + URLSessionHTMLFetcher
│   └── URLValidating.swift      Protocol + HEADRequestValidator
├── Parsing/
│   ├── MetadataParsing.swift    Protocol
│   ├── MetaTags.swift           Namespace indexing and precedence
│   └── OpenGraphParser.swift    SwiftSoup lives only here
└── Compatibility/
    └── Deprecations.swift       1.0.x shims, removed in 2.0
```

SwiftSoup is confined to `OpenGraphParser`, so the HTML dependency is swappable without
touching anything else.

## Customisation and testing

`LinkPreview` takes its three collaborators via `init`, all defaulting to the real
implementations:

```swift
public init(
    fetcher: any HTMLFetching = URLSessionHTMLFetcher(),
    parser: any MetadataParsing = OpenGraphParser(),
    validator: any URLValidating = HEADRequestValidator()
)
```

**Use your own session** — custom timeouts, headers, caching or a proxy:

```swift
let configuration = URLSessionConfiguration.default
configuration.timeoutIntervalForRequest = 10
configuration.requestCachePolicy = .returnCacheDataElseLoad

let linkPreview = LinkPreview(
    fetcher: URLSessionHTMLFetcher(session: URLSession(configuration: configuration))
)
```

**Skip media validation** to save two `HEAD` requests per preview:

```swift
struct AlwaysReachable: URLValidating {
    func isReachable(_ url: URL) async -> Bool { true }
}

let linkPreview = LinkPreview(validator: AlwaysReachable())
```

**Test without a network** by stubbing the fetcher:

```swift
struct StubFetcher: HTMLFetching {
    let html: String
    func fetchHTML(from url: URL) async throws -> String { html }
}

let linkPreview = LinkPreview(fetcher: StubFetcher(html: "<html>…</html>"))
let preview = try await linkPreview.fetchMetadata(of: url)
```

## Behaviour worth knowing

- **Three requests per preview.** One `GET` for the page, then concurrent `HEAD` requests for
  the image and video URLs. Inject a permissive `URLValidating` to skip the `HEAD` requests.
- **`iconURL` calls out to Google.** Favicons come from
  `https://www.google.com/s2/favicons?domain=<host>&sz=64`, which means the host of every
  previewed link is disclosed to Google when that URL is loaded. The URL is only constructed
  here — nothing is requested until your UI loads it. If that is unacceptable, ignore
  `iconURL` and resolve favicons yourself.
- **`id` is new on every fetch.** Two previews of the same URL are not equal by `id`. Key
  your caches on `url`, not `id`.
- **Unreachable media becomes `nil`, it does not fail the preview.** The rest of the
  metadata is returned intact.
- **No caching.** Every call hits the network. Wrap it, or pass a session with a
  `URLCache`-backed configuration.
- **No HTML sanitisation.** `title` and `description` are page-controlled strings. Treat
  them as untrusted input — SwiftUI `Text` is safe; a `WKWebView` is not.

## Known limitations

- **YouTube and similar sites report no `videoURL`.** They publish `og:video:url` and
  `og:video:secure_url` rather than a bare `og:video`, which is all that is read today. There
  is a failing-on-purpose test (`withKnownIssue`) pinning this, so it will be noticed if fixed.
- **`undecodableHTML` and `parsingFailed` appear to be unreachable.** ISO-8859-1 decodes any
  byte sequence, and SwiftSoup accepted every malformed input tried. They remain declared for
  safety.
- **No JavaScript execution.** Metadata rendered client-side is invisible to this library.
- **No redirect or robots policy.** `URLSession` defaults apply; `robots.txt` is not consulted.

## Testing the package

```bash
swift test                                   # 80 tests, offline and deterministic
swift test --enable-code-coverage
LINKPREVIEW_LIVE_TESTS=1 swift test          # also hit real pages
```

The offline suite covers 93% of regions / 99% of lines. It includes trimmed captures of real
pages (GitHub, YouTube, Wikipedia, Apple) under `Tests/LinkPreviewTests/Fixtures`, where the
retained tags are byte-for-byte as served. Networking is tested through a `URLProtocol` stub
that encodes the desired response in the request URL, so there is no shared mutable state
between tests.

The live suite is skipped unless `LINKPREVIEW_LIVE_TESTS` is set, and exists to catch the web
changing under the frozen fixtures.

## Upgrading from 1.0.2

**No code changes are required.** 1.0.3 keeps every earlier symbol working, including the
Codable wire format, so previously persisted previews still decode. You will see deprecation
warnings pointing at the new names.

| 1.0.2 and earlier | 1.0.3 | Notes |
|---|---|---|
| `LinkPreviewModal` | `LinkPreviewMetadata` | Deprecated `typealias` retained |
| `preview.currentcy` | `preview.currency` | Deprecated property retained; JSON key stays `currentcy` |
| `playSystemAudio(_:)` | — | Deprecated, unrelated to previews, removed in 2.0 |

Behaviour that changed — all bug fixes, but visible:

- `title` is no longer overwritten by `og:type` or `og:site_name`.
- Tag precedence is namespace-ordered instead of last-tag-wins.
- Relative image URLs resolve correctly instead of being mangled or dropped.
- `og:image` now beats `<link as="image">` — on YouTube this upgrades the image from
  `hqdefault.jpg` to `maxresdefault.jpg`.
- The completion-handler path now applies the HTTP status check, so an error page returns
  `nil` instead of a preview parsed out of the 404 body.
- Non-UTF-8 pages decode instead of throwing.

To silence the deprecation warnings, rename `LinkPreviewModal` → `LinkPreviewMetadata` and
`currentcy` → `currency`, and drop any `playSystemAudio` calls.

## Contributing

Issues and pull requests are welcome.

- Run `swift test` before opening a PR; new behaviour needs a test.
- Parsing changes should come with a fixture. Real captured markup is strongly preferred over
  hand-written HTML — see `Tests/LinkPreviewTests/Fixtures/README.md`.
- The `Example/` app is an Xcode project that builds against the local package and is useful
  for eyeballing a change.

## License

MIT — see [LICENSE](LICENSE).
