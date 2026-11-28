import Foundation
import Security

/// RFC 3161 client. MoldSign's default server is the national PKI endpoint.
public enum Timestamp {
    public static let defaultServer = "http://tsp.pki.gov.md/moldsign2/"
    public static let certifiedRequest = true

    public static func request(digest: Data, hash: HashAlgorithm = .sha256, nonce: Data? = nil) -> (der: Data, nonce: Data) {
        var n = nonce ?? Data(count: 8)
        if nonce == nil { _ = n.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 8, $0.baseAddress!) } }
        n[n.startIndex] &= 0x7F
        let imprint = DER.sequence(DER.sequence(DER.oid(hash.oid), DER.null()), DER.octet(digest))
        return (DER.sequence(DER.integer(1), imprint, DER.integer(unsigned: n), DER.bool(certifiedRequest)), n)
    }

    /// Validates a server reply and returns the token. The token must bind to our exact digest and nonce.
    public static func parseResponse(_ data: Data, digest: Data, nonce: Data) throws -> Data {
        let root = try ASN1.parse(data)
        let status = try root.child(0).child(0).content
        guard let code = status.last, code <= 1, status.count == 1 else {
            throw SemnaError.timestampFailed("status \(status.hex)")
        }
        let token = try root.child(1)
        let info = try parseToken(token.raw)
        guard info.imprint == digest else { throw SemnaError.timestampFailed("response is for different data") }
        guard let content = info.signature.content, CMS.verify(info.signature, contentDigest: { $0.hash(content) }) else {
            throw SemnaError.timestampFailed("the token signature is not valid")
        }
        var expected = [UInt8](nonce)
        while expected.first == 0 { expected.removeFirst() }
        var got = [UInt8](info.nonce ?? Data())
        while got.first == 0 { got.removeFirst() }
        guard expected == got else { throw SemnaError.timestampFailed("response nonce mismatch") }
        return token.raw
    }

    public struct TokenInfo {
        public let imprint: Data
        public let imprintHash: HashAlgorithm
        public let genTime: Date
        public let nonce: Data?
        public let signature: CMS.ParsedSignature
    }

    public static func parseToken(_ der: Data) throws -> TokenInfo {
        let parsed = try CMS.parseSignedData(der)
        guard let content = parsed.content else { throw SemnaError.timestampFailed("empty token") }
        let tst = try ASN1.parse(content)
        let imprintNode = try tst.child(2)
        guard let oid = try imprintNode.child(0).child(0).oid, let hash = HashAlgorithm(oid: oid) else {
            throw SemnaError.timestampFailed("unknown hash")
        }
        guard let genTime = try tst.child(4).date else { throw SemnaError.timestampFailed("no time") }
        // After genTime: optional accuracy (SEQUENCE), ordering (BOOLEAN), nonce (INTEGER).
        let nonce = tst.children.dropFirst(5).first { $0.tag == 0x02 }?.content
        return TokenInfo(imprint: try imprintNode.child(1).octets, imprintHash: hash, genTime: genTime, nonce: nonce, signature: parsed)
    }

    /// Confirms a token covers `data` and that its own signature is valid.
    public static func verifyToken(_ der: Data, covers data: Data) -> (valid: Bool, time: Date?, signer: Certificate?) {
        guard let info = try? parseToken(der), let content = info.signature.content else { return (false, nil, nil) }
        let signed = CMS.verify(info.signature) { $0.hash(content) }
        return (signed && info.imprintHash.hash(data) == info.imprint, info.genTime, info.signature.signer)
    }

    private final class HostSet: @unchecked Sendable {
        private let lock = NSLock()
        private var hosts = Set<String>()
        func contains(_ h: String) -> Bool { lock.lock(); defer { lock.unlock() }; return hosts.contains(h) }
        func insert(_ h: String) { lock.lock(); hosts.insert(h); lock.unlock() }
    }
    private static let plainOnly = HostSet()

    /// Same request shape as iText's TSA client, which is what MoldSign uses against this server.
    private static let headers = ["Content-Type": "application/timestamp-query", "Content-Transfer-Encoding": "binary"]

    private static func exchange(url: URL, digest: Data, trust: TrustStore, configuration: URLSessionConfiguration, timeout: TimeInterval = 15) throws -> Data {
        let req = request(digest: digest)
        let reply = try NetFetch.send(url: url, body: req.der, headers: headers, timeout: timeout, configuration: configuration)
        guard reply.status == 200 else { throw SemnaError.timestampFailed("HTTP \(reply.status) (\(url.host ?? ""))") }
        var body = reply.body
        // Some servers base64 encode the reply, and iText accepts that too.
        let encoding = reply.headers["content-encoding"] ?? reply.headers["content-transfer-encoding"]
        if encoding?.lowercased() == "base64", let decoded = Data(base64Encoded: body, options: .ignoreUnknownCharacters) { body = decoded }
        let token = try parseResponse(body, digest: digest, nonce: req.nonce)
        guard isFromTrustedAuthority(token, store: trust) else { throw SemnaError.timestampFailed("the timestamp authority is not on the trust list (\(url.host ?? ""))") }
        return token
    }

    /// Asks the server for a token, and blocks the calling background thread.
    ///
    /// The transport is a convenience: a token is only accepted when it matches our digest and nonce, is correctly
    /// signed, and comes from a trusted timestamp authority. So https is tried first where a server might offer it, and
    /// plain http stays as a fallback, because that is all the national server provides.
    static func fetch(digest: Data, server: String, trust: TrustStore, configuration: URLSessionConfiguration, pause: TimeInterval) throws -> Data {
        guard let url = URL(string: server), let host = url.host, let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            throw SemnaError.timestampFailed("bad server address")
        }
        if scheme == "http", !host.allSatisfy({ $0.isNumber || $0 == "." }), host != "localhost", !plainOnly.contains(host),
           var c = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            c.scheme = "https"
            c.port = nil
            if let secure = c.url {
                if let token = try? exchange(url: secure, digest: digest, trust: trust, configuration: configuration, timeout: 4) { return token }
                // Remembered until the app restarts, so a server with no https costs this delay only once.
                plainOnly.insert(host)
            }
        }
        let attempts = 3
        for attempt in 1...attempts {
            do {
                return try exchange(url: url, digest: digest, trust: trust, configuration: configuration)
            } catch NetFetch.Failure.connection(let why) {
                if attempt == attempts { throw SemnaError.timestampFailed("\(why) (\(host))") }
                Thread.sleep(forTimeInterval: pause * Double(attempt))
            } catch NetFetch.Failure.invalid(let why) {
                throw SemnaError.timestampFailed("\(why) (\(host))")
            }
        }
        throw SemnaError.timestampFailed("no response (\(host))")
    }

    public static func fetch(digest: Data, server: String, trust: TrustStore = .moldova) throws -> Data {
        try fetch(digest: digest, server: server, trust: trust, configuration: .ephemeral, pause: 1)
    }

    /// True when a token is correctly signed by a certificate on the trust list that may issue timestamps.
    public static func isFromTrustedAuthority(_ der: Data, store: TrustStore, checkRevocation: Bool = false) -> Bool {
        guard let info = try? parseToken(der), let content = info.signature.content,
              CMS.verify(info.signature, contentDigest: { $0.hash(content) }), info.signature.signer.allowsTimestamping else { return false }
        if case .trusted = store.evaluate(info.signature.signer, at: info.genTime, intermediates: info.signature.certificates, checkRevocation: checkRevocation) { return true }
        return false
    }

    /// Confirms a token covers `data`, is correctly signed, and comes from an authority on the trust list.
    /// Only then may its time be relied on: an untrusted timestamp could otherwise rescue an expired certificate.
    public static func evaluate(_ der: Data, covers data: Data, store: TrustStore, checkRevocation: Bool) -> (valid: Bool, time: Date?) {
        let t = verifyToken(der, covers: data)
        guard t.valid, let time = t.time else { return (false, t.time) }
        return (isFromTrustedAuthority(der, store: store, checkRevocation: checkRevocation), time)
    }
}
