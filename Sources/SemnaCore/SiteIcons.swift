import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Website icons for the Websites screen, so a site can be recognised at a glance.
///
/// Privacy: the icon only ever comes from the website itself, over https: the `<link rel="icon">` or
/// `apple-touch-icon` named on its home page, else `/favicon.ico`. No third-party favicon service is used, because
/// that would tell it which sites the person signs on. Requests go through NetFetch, so the proxy setting applies.
///
/// Safety: downloads are size-limited, SVG is refused outright (it is a document, not an image), and only common
/// bitmap formats are decoded, through ImageIO, after a size check. What is cached is Semna's own small PNG
/// re-encoding, never the downloaded bytes.
public enum SiteIconFetcher {
    public static let maxIconBytes = 256 << 10
    public static let maxPageBytes = 2 << 20
    /// The cached image's edge, in pixels. Enough for 32-point icons on Retina screens.
    public static let pixelSize = 64

    public enum Failure: Error, Equatable { case notHTTPS, noIcon, unsupported }

    /// Fetches, checks and re-encodes the icon of `origin` (https://host). Blocking, so call it off the main thread.
    public static func fetch(origin: String, get: (URL, Int) throws -> (status: Int, body: Data) = defaultGet) throws -> Data {
        guard let site = URL(string: origin), site.scheme?.lowercased() == "https", let host = site.host?.lowercased() else { throw Failure.notHTTPS }
        let home = URL(string: "https://\(host)/")!
        var candidates: [URL] = []
        if let page = try? get(home, maxPageBytes), page.status == 200 {
            candidates = iconLinks(in: page.body, base: home).filter { sameSite($0, host: host) }
        }
        candidates.append(URL(string: "https://\(host)/favicon.ico")!)
        for url in candidates {
            guard let reply = try? get(url, maxIconBytes), reply.status == 200, let png = normalize(reply.body) else { continue }
            return png
        }
        throw Failure.noIcon
    }

    public static let defaultGet: (URL, Int) throws -> (status: Int, body: Data) = { url, limit in
        let r = try NetFetch.send(method: "GET", url: url, headers: ["Accept": "text/html,image/*;q=0.9"], timeout: 15, limit: limit)
        return (r.status, r.body)
    }

    /// The site's own host or a subdomain of it, plus example.md for www.example.md, over https only. Never a
    /// parent such as gov.md for msign.gov.md, which belongs to someone else.
    static func sameSite(_ url: URL, host: String) -> Bool {
        guard url.scheme?.lowercased() == "https", let h = url.host?.lowercased() else { return false }
        return h == host || h.hasSuffix("." + host) || (host.hasPrefix("www.") && h == String(host.dropFirst(4)))
    }

    /// Icon links from the page's head, best first: apple-touch-icon (large PNG), then icons by declared size.
    /// SVG links are left out.
    static func iconLinks(in html: Data, base: URL) -> [URL] {
        let text = String(decoding: html.prefix(maxPageBytes), as: UTF8.self)
        let head = text.range(of: "</head>", options: .caseInsensitive).map { String(text[..<$0.lowerBound]) } ?? text
        guard let tag = try? NSRegularExpression(pattern: "<link\\b[^>]*>", options: [.caseInsensitive]) else { return [] }
        var found: [(url: URL, score: Int)] = []
        for match in tag.matches(in: head, range: NSRange(head.startIndex..., in: head)) {
            guard let r = Range(match.range, in: head) else { continue }
            let element = String(head[r])
            guard let rel = attribute("rel", in: element)?.lowercased(), let href = attribute("href", in: element) else { continue }
            let rels = Set(rel.split(separator: " ").map(String.init))
            guard rels.contains("icon") || rels.contains("apple-touch-icon") || rels.contains("apple-touch-icon-precomposed") else { continue }
            let type = attribute("type", in: element)?.lowercased() ?? ""
            guard !type.contains("svg"), !href.lowercased().hasSuffix(".svg"), !href.lowercased().hasPrefix("data:"),
                  let url = URL(string: href.replacingOccurrences(of: "&amp;", with: "&"), relativeTo: base)?.absoluteURL else { continue }
            let size = attribute("sizes", in: element).flatMap { Int($0.lowercased().split(separator: "x").first ?? "") } ?? 16
            let score = (rels.contains("icon") ? 0 : 1000) + min(size, 512)
            found.append((url, score))
        }
        return found.sorted { $0.score > $1.score }.map(\.url)
    }

    private static func attribute(_ name: String, in element: String) -> String? {
        let pattern = "\\b\(name)\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s>]+))"
        guard let re = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let m = re.firstMatch(in: element, range: NSRange(element.startIndex..., in: element)) else { return nil }
        for i in 1...3 {
            if let r = Range(m.range(at: i), in: element) { return String(element[r]).trimmingCharacters(in: .whitespaces) }
        }
        return nil
    }

    private static let allowedTypes: Set<String> = [
        UTType.png.identifier, UTType.ico.identifier, UTType.jpeg.identifier, UTType.gif.identifier,
        UTType.bmp.identifier, UTType.webP.identifier,
    ]

    /// Decodes a downloaded icon and returns a small PNG, or nil for anything that is not a plain bitmap.
    public static func normalize(_ data: Data) -> Data? {
        guard !data.isEmpty, data.count <= maxIconBytes else { return nil }
        // SVG and HTML error pages start with markup. Neither is decoded.
        if let first = data.first(where: { ![0x20, 0x09, 0x0A, 0x0D, 0xEF, 0xBB, 0xBF].contains($0) }), first == UInt8(ascii: "<") { return nil }
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, options),
              let type = CGImageSourceGetType(source) as String?, allowedTypes.contains(type) else { return nil }
        // An ICO holds several sizes. Take the largest that is still a sane size.
        var best: (index: Int, edge: Int)?
        for i in 0..<min(CGImageSourceGetCount(source), 16) {
            guard let p = CGImageSourceCopyPropertiesAtIndex(source, i, options) as? [CFString: Any],
                  let w = p[kCGImagePropertyPixelWidth] as? Int, let h = p[kCGImagePropertyPixelHeight] as? Int,
                  w > 0, h > 0, w <= 1024, h <= 1024 else { continue }
            if best == nil || min(w, h) > best!.edge { best = (i, min(w, h)) }
        }
        guard let best else { return nil }
        let thumb = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: pixelSize, kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, best.index, thumb) else { return nil }
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, image, nil)
        return CGImageDestinationFinalize(dest) ? out as Data : nil
    }
}

/// The icons on disk, in Application Support/Semna/SiteIcons, one small PNG per website.
public final class SiteIconCache: @unchecked Sendable {
    public static let shared = SiteIconCache()
    /// An icon is fetched again after this long, so a site's new logo shows up eventually.
    public static let refreshAfter: TimeInterval = 30 * 24 * 60 * 60
    /// A site with no usable icon is not asked again for a day.
    public static let retryAfter: TimeInterval = 24 * 60 * 60

    public let folder: URL
    private let fetch: (String) throws -> Data

    public init(folder: URL = SignatureHistory.defaultURL.deletingLastPathComponent().appendingPathComponent("SiteIcons"),
                fetch: @escaping (String) throws -> Data = { try SiteIconFetcher.fetch(origin: $0) }) {
        self.folder = folder
        self.fetch = fetch
    }

    private func name(_ origin: String) -> String { String(HashAlgorithm.sha256.hash(Data(origin.lowercased().utf8)).hex.prefix(32)) }
    private func iconURL(_ origin: String) -> URL { folder.appendingPathComponent(name(origin) + ".png") }
    private func missURL(_ origin: String) -> URL { folder.appendingPathComponent(name(origin) + ".none") }

    public func icon(for origin: String) -> Data? { try? Data(contentsOf: iconURL(origin)) }

    private func age(_ url: URL, now: Date) -> TimeInterval? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate).map { now.timeIntervalSince($0) }
    }

    /// No icon yet, or one older than 30 days, and no recent failed attempt.
    public func needsRefresh(_ origin: String, now: Date = Date()) -> Bool {
        if let a = age(iconURL(origin), now: now) { return a >= Self.refreshAfter || a < -60 }
        if let a = age(missURL(origin), now: now) { return a >= Self.retryAfter || a < -60 }
        return true
    }

    /// Fetches and stores the icon. Blocking. Returns the new icon, or nil when the site has none Semna can use, in
    /// which case an older cached icon is kept.
    @discardableResult
    public func refresh(_ origin: String) -> Data? {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        do {
            let png = try fetch(origin)
            try png.write(to: iconURL(origin), options: .atomic)
            try? FileManager.default.removeItem(at: missURL(origin))
            return png
        } catch {
            if icon(for: origin) != nil {
                // Keep the old one, and try again in a day rather than in 30.
                try? FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(Self.retryAfter - Self.refreshAfter)], ofItemAtPath: iconURL(origin).path)
            } else {
                try? Data().write(to: missURL(origin))
            }
            return nil
        }
    }

    public func remove(_ origin: String) {
        try? FileManager.default.removeItem(at: iconURL(origin))
        try? FileManager.default.removeItem(at: missURL(origin))
    }
}
