import Foundation

/// One thing a website did through the browser link. Holds no document contents and no PIN.
public struct WebsiteEvent: Codable, Identifiable, Hashable, Sendable {
    public enum Outcome: String, Codable, Sendable {
        case waiting        // Waiting for the user in the approval window.
        case signed         // Signed, and the site has not collected it yet.
        case delivered      // The site collected the signature.
        case cancelled      // The user said no, or closed the window.
        case expired        // Nobody answered in time.
        case failed         // Something went wrong in Semna or on the token.
        case refused        // Semna refused a request it could not act on.
        case blocked        // A site outside the allowlist tried to use the link.
        case siteError      // Recorded by the user: an error shown by the website itself.
        case siteAccepted   // Recorded by the user: the website confirmed the signature.
    }
    public enum Reason: String, Codable, Sendable {
        case wrongPIN, pinLocked, pukLocked, token, timestamp, badRequest, noCertificate, busy, unsupportedFormat, notShared, other
    }

    public var id = UUID()
    public var date = Date()
    public var origin: String
    public var outcome: Outcome
    public var reason: Reason?
    /// Free text from the user for website errors. Never filled from the network.
    public var message: String?
    /// The site's own reference, sent with the request or typed in by the user.
    public var requestID: String?
    public var documentSHA256: String?
    public var documentSize: Int?
    public var contentType: String?
    public var signFormat: String?
    public var signatureType: String?
    public var requestedAlgorithm: String?
    public var alreadySignedByYou = false
    public var existingSignatures = 0

    public init(origin: String, outcome: Outcome, reason: Reason? = nil, message: String? = nil, requestID: String? = nil) {
        self.origin = origin; self.outcome = outcome; self.reason = reason; self.message = message; self.requestID = requestID
    }

    public var isProblem: Bool {
        switch outcome {
        case .failed, .refused, .blocked, .siteError, .expired: true
        default: false
        }
    }
    public var host: String { URL(string: origin)?.host ?? origin }
}

/// The saved record of website requests, readable only by this user and kept on this Mac.
public final class WebsiteActivity: @unchecked Sendable {
    public let url: URL
    private let lock = NSLock()
    private var items: [WebsiteEvent] = []
    private var lastBlocked: [String: Date] = [:]
    static let limit = 500

    public static var defaultURL: URL {
        SignatureHistory.defaultURL.deletingLastPathComponent().appendingPathComponent("website-activity.json")
    }

    public init(url: URL = WebsiteActivity.defaultURL) {
        self.url = url
        guard let data = try? Data(contentsOf: url) else { return }
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        if let decoded = try? d.decode([WebsiteEvent].self, from: data) {
            // A request still "waiting" from an earlier run can no longer be answered.
            items = decoded.map { var e = $0; if e.outcome == .waiting { e.outcome = .expired }; return e }
        } else {
            let aside = url.deletingPathExtension().appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: aside)
        }
    }

    private func persist() {
        let fm = FileManager.default
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard (try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])) != nil,
              let data = try? e.encode(items), (try? data.write(to: url, options: .atomic)) != nil else { return }
        try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    public var events: [WebsiteEvent] {
        lock.lock(); defer { lock.unlock() }
        return items.sorted { $0.date > $1.date }
    }

    public func add(_ event: WebsiteEvent) {
        lock.lock(); defer { lock.unlock() }
        items.append(event)
        if items.count > Self.limit { items.removeFirst(items.count - Self.limit) }
        persist()
    }

    public func update(_ id: UUID, _ change: (inout WebsiteEvent) -> Void) {
        lock.lock(); defer { lock.unlock() }
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[i])
        persist()
    }

    /// At most one entry a minute per site, so a hostile page cannot flood the record.
    public func recordBlocked(origin: String, now: Date = Date()) {
        lock.lock()
        let recent = lastBlocked[origin].map { now.timeIntervalSince($0) < 60 } ?? false
        if !recent { lastBlocked[origin] = now }
        // Any local program can send a new made-up Origin with each request, so entries older than the minute they
        // matter for are dropped instead of piling up for as long as the app runs.
        if lastBlocked.count > 1000 { lastBlocked = lastBlocked.filter { now.timeIntervalSince($0.value) < 60 } }
        lock.unlock()
        if !recent {
            var e = WebsiteEvent(origin: String(origin.prefix(200)), outcome: .blocked)
            e.date = now
            add(e)
        }
    }

    public func remove(_ ids: Set<UUID>) {
        lock.lock(); defer { lock.unlock() }
        items.removeAll { ids.contains($0.id) }
        persist()
    }

    public func clear() {
        lock.lock(); defer { lock.unlock() }
        items = []
        persist()
    }

    /// One row per website that was refused, newest first.
    public var blockedSites: [BlockedSite] {
        var found: [String: BlockedSite] = [:]
        for event in events where event.outcome == .blocked {
            if var site = found[event.origin] {
                site.attempts += 1
                site.last = max(site.last, event.date)
                found[event.origin] = site
            } else {
                found[event.origin] = BlockedSite(origin: event.origin, attempts: 1, last: event.date)
            }
        }
        return found.values.sorted { $0.last > $1.last }
    }

    /// Forgets every refused attempt by this one website. Other records and other websites are untouched.
    public func removeBlocked(origin: String) {
        lock.lock(); defer { lock.unlock() }
        items.removeAll { $0.outcome == .blocked && $0.origin == origin }
        persist()
    }

    /// Clears the activity list while keeping the blocked websites, which have their own section.
    public func clearActivity() {
        lock.lock(); defer { lock.unlock() }
        items.removeAll { $0.outcome != .blocked }
        persist()
    }

    /// When this exact file last went back to this site, if it has.
    public func lastDelivery(ofSHA256 sha: String, origin: String) -> Date? {
        events.first { $0.documentSHA256 == sha && $0.origin == origin && $0.outcome == .delivered }?.date
    }
}

/// A website outside the allowed list that tried to reach Semna.
public struct BlockedSite: Identifiable, Equatable, Sendable {
    public let origin: String
    public var attempts: Int
    public var last: Date
    public var id: String { origin }
}

/// What the user should know before approving a request.
public struct BrowserSignWarnings: Equatable, Sendable {
    public var existingSignatures = 0
    public var signedByYou = false
    public var deliveredBefore: Date?
    public init() {}
}

extension BrowserSigning {
    public static func warnings(for r: BrowserSignRequest, activity: WebsiteActivity?) -> BrowserSignWarnings {
        var w = BrowserSignWarnings()
        if r.isPDF {
            let signers = PDFVerifier.existingSigners(r.data)
            w.existingSignatures = signers.count
            w.signedByYou = signers.contains { $0.der == r.certificateDER }
        }
        w.deliveredBefore = activity?.lastDelivery(ofSHA256: HashAlgorithm.sha256.hash(r.data).hex, origin: r.origin)
        return w
    }
}

extension PDFVerifier {
    /// Who has already signed this PDF, read from the document. Says nothing about whether those signatures hold.
    public static func existingSigners(_ data: Data) -> [Certificate] {
        ((try? verify(data)) ?? []).compactMap(\.signer)
    }
}
