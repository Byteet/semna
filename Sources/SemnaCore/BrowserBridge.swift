import CoreGraphics
import Foundation
import Network

public struct LinkRequest {
    public var method: String
    public var path: String
    public var query: [String: String]
    public var headers: [String: String]   // Lowercase names.
    public var body: Data
    public init(method: String, path: String, query: [String: String] = [:], headers: [String: String] = [:], body: Data = Data()) {
        self.method = method; self.path = path; self.query = query; self.headers = headers; self.body = body
    }
}

public struct LinkResponse {
    public var status: Int
    public var headers: [String: String] = [:]
    public var body = Data()
    public init(status: Int, headers: [String: String] = [:], body: Data = Data()) { self.status = status; self.headers = headers; self.body = body }
}

/// A verified request from an allowed site. The page's own claims about itself are not trusted, only `origin`.
public struct BrowserSignRequest: Identifiable, Sendable {
    public let id = UUID()
    public let origin: String
    public let data: Data
    public let contentType: String
    public let signFormat: String
    public let signatureType: String
    public let certificateDER: Data
    /// What the website asked for. Only ever followed through `signingAlgorithm`.
    public let requestedAlgorithm: String

    public init(origin: String, data: Data, contentType: String, signFormat: String, signatureType: String, certificateDER: Data, requestedAlgorithm: String = "") {
        self.requestedAlgorithm = requestedAlgorithm
        self.origin = origin; self.data = data; self.contentType = contentType
        self.signFormat = signFormat; self.signatureType = signatureType; self.certificateDER = certificateDER
    }

    /// As in MoldSign, the requested format decides this and the content type does not. Only PAdES is a PDF.
    public var isPDF: Bool { ["PADES", "PADES-T"].contains(signFormat.uppercased()) }

    /// The longest request that may use SHA-1. Sign-in challenges are far shorter than any document.
    public static let legacySHA1Limit = 4096

    /// Some government sign-in pages ask for SHA-1, and MoldSign follows them. SHA-1 is too weak for documents, because
    /// collisions can be manufactured, so it is honoured only for a short sign-in challenge, never for a PDF or anything longer.
    public var usesLegacySHA1: Bool {
        !isPDF && data.count <= Self.legacySHA1Limit && ["SHA-1", "SHA1"].contains(requestedAlgorithm.uppercased())
    }

    public var signingAlgorithm: SignatureAlgorithm {
        usesLegacySHA1 ? SignatureAlgorithm(hash: .sha1, padding: .pkcs1) : .standard
    }
    public var wantsTimestamp: Bool { signFormat.uppercased().hasSuffix("-T") || wantsCompleteReferences }
    public var wantsCompleteReferences: Bool { signFormat.uppercased() == "XADES-C" }
    /// Formats Semna can really produce. Anything else is refused rather than quietly signed in a weaker form.
    public static func canProduce(signFormat: String) -> Bool {
        ["PADES", "PADES-T", "XADES", "XADES-BES", "XADES-T", "XADES-C", ""].contains(signFormat.uppercased())
    }
    public var host: String { URL(string: origin)?.host ?? origin }
}

public struct LinkLogEntry: Identifiable, Sendable {
    public let id = UUID()
    public let date: Date
    public let method: String
    public let path: String
    public let origin: String
    public let status: Int
    public let note: String
    /// What the page asked for and sent, which shows the format a real site uses.
    public let accept: String
    public let contentType: String
}

/// The rules of the browser link, separate from the network so each can be tested on its own.
///
/// Compared with the API it stands in for: an exact allowlist with no wildcards or plain HTTP, no `*` CORS, a Host
/// check against DNS rebinding, results bound to the requesting site and returned once, and nothing written to disk.
public final class BrowserBridge: @unchecked Sendable {
    public typealias CertificateSource = () async -> [(certificate: Certificate, label: String)]
    public typealias Approver = (BrowserSignRequest) async throws -> Data
    public typealias Consent = @Sendable (String) async -> Bool

    public static let maxBody = 64 << 20
    /// Exact origins. Anything else is refused, however similar it looks.
    public static let defaultAllowedOrigins = ["https://msign.gov.md"]

    private let lock = NSLock()
    private let allowed: () -> Set<String>
    private let certificates: CertificateSource
    private let approver: Approver
    private let consent: Consent
    private let expectedHosts: Set<String>
    private let activity: WebsiteActivity?
    private final class Session {
        let origin: String
        let contentType: String
        let eventID: UUID
        let task: Task<Result<Data, Error>, Never>
        let created = Date()
        init(origin: String, contentType: String, eventID: UUID, task: Task<Result<Data, Error>, Never>) {
            self.origin = origin; self.contentType = contentType; self.eventID = eventID; self.task = task
        }
    }
    private var sessions: [String: Session] = [:]
    private var pending = 0
    private var entries: [LinkLogEntry] = []

    public init(expectedHosts: Set<String>, allowed: @escaping () -> Set<String>, certificates: @escaping CertificateSource, approver: @escaping Approver, consent: @escaping Consent = { _ in true }, activity: WebsiteActivity? = nil) {
        self.consent = consent
        self.expectedHosts = expectedHosts
        self.activity = activity
        self.allowed = allowed
        self.certificates = certificates
        self.approver = approver
    }

    /// Recent requests for diagnosis. Records routes and status only, never document data.
    public var log: [LinkLogEntry] { lock.lock(); defer { lock.unlock() }; return entries }
    public func clearLog() { lock.lock(); entries = []; lock.unlock() }

    private func record(_ r: LinkRequest, _ origin: String, _ status: Int, _ note: String) {
        lock.lock(); defer { lock.unlock() }
        entries.append(LinkLogEntry(date: Date(), method: r.method, path: r.path, origin: origin, status: status, note: note,
                                    accept: r.headers["accept"] ?? "", contentType: r.headers["content-type"] ?? ""))
        if entries.count > 100 { entries.removeFirst(entries.count - 100) }
    }

    private func refuse(_ status: Int, _ reason: String, cors: [String: String] = [:]) -> LinkResponse {
        var headers = cors
        headers["error"] = reason
        return LinkResponse(status: status, headers: headers)
    }

    /// The original lists XML first, so a page with no preference gets XML. A clear request for JSON gets JSON.
    static func wantsJSON(accept: String?) -> Bool {
        guard let accept, !accept.isEmpty else { return false }
        var best: (json: Bool, q: Double)?
        for part in accept.split(separator: ",") {
            let pieces = part.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            guard let type = pieces.first else { continue }
            let q = pieces.dropFirst().first { $0.hasPrefix("q=") }.flatMap { Double($0.dropFirst(2)) } ?? 1
            let isJSON: Bool
            switch type {
            case "application/json", "text/javascript": isJSON = true
            case "application/xml", "text/xml", "*/*", "application/*": isJSON = false
            default: continue
            }
            if best == nil || q > best!.q { best = (isJSON, q) }
        }
        return best?.json ?? false
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;")
    }

    /// The field order and element names MoldSign's serializer produces.
    private static let certificateFields = ["certificateId", "label", "providerId", "policy", "certificateName", "subjectDN", "issuerDN", "authority", "trusted", "verified", "privateKeyPresent", "certificateBase64"]

    private static func certificatesXML(_ list: [[String: Any]]) -> Data {
        let items = list.map { c -> String in
            let fields = certificateFields.map { name -> String in
                let v = c[name].map { "\($0)" } ?? ""
                let text = (c[name] as? Bool).map { $0 ? "true" : "false" } ?? v
                return text.isEmpty ? "<\(name)/>" : "<\(name)>\(escape(text))</\(name)>"
            }.joined()
            return "<certificateModel>\(fields)</certificateModel>"
        }.joined()
        return Data("<CertificateListModel><certificateModel>\(items)</certificateModel></CertificateListModel>".utf8)
    }

    private func reply(accept: String?, json object: [String: Any], xml: Data, cors: [String: String]) -> LinkResponse {
        var headers = cors
        if Self.wantsJSON(accept: accept) {
            headers["Content-Type"] = "application/json"
            return LinkResponse(status: 200, headers: headers, body: (try? JSONSerialization.data(withJSONObject: object)) ?? Data())
        }
        headers["Content-Type"] = "application/xml"
        return LinkResponse(status: 200, headers: headers, body: xml)
    }

    /// Reads a sign request sent as JSON or XML into the same shape.
    static func parseSignBody(_ body: Data, contentType: String?) -> [String: Any]? {
        if let contentType, contentType.lowercased().contains("xml") { return SignXMLReader.parse(body) }
        if let j = try? JSONSerialization.jsonObject(with: body) as? [String: Any] { return j }
        return body.first == UInt8(ascii: "<") ? SignXMLReader.parse(body) : nil
    }

    private func cors(_ origin: String) -> [String: String] {
        [
            "Access-Control-Allow-Origin": origin,
            "Vary": "Origin",
            "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
            "Access-Control-Allow-Headers": "Origin, x-requested-with, content-type, accept, error, Location",
            "Access-Control-Expose-Headers": "Origin, x-requested-with, content-type, accept, error, Location, sessionId",
            "Access-Control-Allow-Private-Network": "true",
            "Access-Control-Max-Age": "3600",
        ]
    }

    /// Whether a request with these headers would get past the Host and Origin checks. Lets the server refuse
    /// before reading a body. `route` still makes the real decision.
    func admits(headers: [String: String]) -> Bool {
        guard let host = headers["host"]?.lowercased(), expectedHosts.contains(host) else { return false }
        return allowed().contains(headers["origin"] ?? "")
    }

    public func handle(_ request: LinkRequest) async -> LinkResponse {
        let origin = request.headers["origin"] ?? ""
        let response = await route(request, origin: origin)
        record(request, origin, response.status, response.headers["error"] ?? "")
        return response
    }

    private func route(_ r: LinkRequest, origin: String) async -> LinkResponse {
        // A rebinding attack reaches this port under another name. The Host header exposes it.
        guard let host = r.headers["host"]?.lowercased(), expectedHosts.contains(host) else {
            return refuse(403, "Wrong host")
        }
        // No Origin means this is not a web page, and nothing else has any business here.
        guard allowed().contains(origin) else {
            if !origin.isEmpty { activity?.recordBlocked(origin: origin) }
            return refuse(401, "Web site not authorized")
        }
        let headers = cors(origin)
        if r.method == "OPTIONS" { return LinkResponse(status: 200, headers: headers) }
        let parts = r.path.split(separator: "/").map(String.init)
        switch (r.method, parts.first) {
        case ("GET", "hello"):
            var h = headers
            h["Content-Type"] = "text/plain"
            return LinkResponse(status: 200, headers: h, body: Data("Hello world".utf8))
        case ("GET", "certificates") where parts.count == 1:
            return await listCertificates(origin: origin, headers, accept: r.headers["accept"])
        case ("POST", "sign") where parts == ["sign", "data"]:
            return await startSigning(r, origin: origin, headers: headers)
        case ("GET", "sign") where parts.count == 5 && parts[1] == "data":
            return await collect(session: parts[3], origin: origin, headers: headers, accept: r.headers["accept"])
        default:
            return refuse(404, "Not supported", cors: headers)
        }
    }

    private func certificateJSON(_ c: Certificate, label: String) -> [String: Any] {
        [
            "certificateId": c.sha256.hex, "label": label, "providerId": "PKCS11", "policy": c.policyOID ?? "",
            "certificateName": c.displayName, "subjectDN": c.subject.rfc2253, "issuerDN": c.issuer.rfc2253,
            "authority": false, "trusted": true, "verified": 0, "privateKeyPresent": true,
            "certificateBase64": c.der.base64EncodedString(),
        ]
    }

    private func listCertificates(origin: String, _ headers: [String: String], accept: String?) async -> LinkResponse {
        // Saying no looks like having no certificate, so a site learns nothing about you.
        // With no token in the reader there is nothing to share, and so nothing to ask about yet.
        let available = await certificates()
        let shared = available.isEmpty ? false : await consent(origin)
        let list = shared ? available.map { certificateJSON($0.certificate, label: $0.label) } : []
        return reply(accept: accept, json: ["certificateModel": list], xml: Self.certificatesXML(list), cors: headers)
    }

    private func startSigning(_ r: LinkRequest, origin: String, headers: [String: String]) async -> LinkResponse {
        guard let body = Self.parseSignBody(r.body, contentType: r.headers["content-type"]),
              let base64 = body["data"] as? String, let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters), !data.isEmpty else {
            activity?.add(WebsiteEvent(origin: origin, outcome: .refused, reason: .badRequest))
            return refuse(400, "Invalid API usage", cors: headers)
        }
        // httpCallBackURL is ignored on purpose: results only ever go back to the page that asked.
        let contentType = body["contentType"] as? String ?? ""
        let signFormat = body["signFormat"] as? String ?? ""
        // contentType "XAdES" means the data is an existing signature to extend, which Semna doesn't do for websites.
        guard BrowserSignRequest.canProduce(signFormat: signFormat), contentType.caseInsensitiveCompare("XAdES") != .orderedSame else {
            var refused = WebsiteEvent(origin: origin, outcome: .refused, reason: .unsupportedFormat)
            refused.signFormat = String(signFormat.prefix(40))
            refused.contentType = String(contentType.prefix(40))
            activity?.add(refused)
            return refuse(400, "Unsupported signature format", cors: headers)
        }
        let certificate = body["certificate"] as? [String: Any]
        guard await consent(origin) else {
            activity?.add(WebsiteEvent(origin: origin, outcome: .refused, reason: .notShared))
            return refuse(403, "The certificate is not shared with this site", cors: headers)
        }
        let available = await certificates().map(\.certificate)
        let chosen: Certificate?
        if let b64 = certificate?["certificateBase64"] as? String, let der = Data(base64Encoded: b64, options: .ignoreUnknownCharacters) {
            chosen = available.first { $0.der == der }
        } else if let id = certificate?["certificateId"] as? String {
            chosen = available.first { $0.sha256.hex == id }
        } else {
            chosen = available.count == 1 ? available.first : nil
        }
        guard let chosen else {
            activity?.add(WebsiteEvent(origin: origin, outcome: .refused, reason: .noCertificate))
            return refuse(400, "card not found", cors: headers)
        }
        let request = BrowserSignRequest(
            origin: origin, data: data, contentType: contentType,
            signFormat: signFormat, signatureType: body["signatureType"] as? String ?? "Embedded",
            certificateDER: chosen.der, requestedAlgorithm: body["algorithm"] as? String ?? "")

        // Only one approval window at a time, so a page cannot bury the user in prompts.
        lock.lock()
        purgeExpired()
        guard pending == 0 else {
            lock.unlock()
            activity?.add(WebsiteEvent(origin: origin, outcome: .refused, reason: .busy))
            return refuse(429, "Another signing request is waiting", cors: headers)
        }
        pending += 1
        lock.unlock()

        // The site's reference is only ever stored and shown, and it is capped so a page cannot fill the record.
        let reference = ((body["httpCallBackID"] as? String) ?? (body["signatureReference"] as? String)).flatMap { $0.isEmpty ? nil : String($0.prefix(120)) }
        var event = WebsiteEvent(origin: origin, outcome: .waiting, requestID: reference)
        event.documentSHA256 = HashAlgorithm.sha256.hash(data).hex
        event.documentSize = data.count
        event.contentType = String(contentType.prefix(40))
        event.signFormat = request.signFormat.isEmpty ? nil : String(request.signFormat.prefix(40))
        event.signatureType = (body["signatureType"] as? String).map { String($0.prefix(40)) }
        event.requestedAlgorithm = (body["algorithm"] as? String).map { String($0.prefix(60)) }
        let warnings = BrowserSigning.warnings(for: request, activity: activity)
        event.existingSignatures = warnings.existingSignatures
        event.alreadySignedByYou = warnings.signedByYou
        let eventID = event.id
        activity?.add(event)
        let log = activity

        let approve = approver
        let task = Task<Result<Data, Error>, Never> { [weak self] in
            let result: Result<Data, Error>
            do { result = .success(try await approve(request)) } catch { result = .failure(error) }
            log?.update(eventID) { e in
                switch result {
                case .success: e.outcome = .signed
                case .failure(let error): (e.outcome, e.reason) = Self.outcome(for: error)
                }
            }
            self?.lock.lock(); self?.pending -= 1; self?.lock.unlock()
            return result
        }
        let sessionID = UUID().uuidString.lowercased()
        lock.lock()
        sessions[sessionID] = Session(origin: origin, contentType: contentType, eventID: eventID, task: task)
        lock.unlock()
        var h = headers
        let pathType = contentType.isEmpty ? (request.isPDF ? "pdf" : "xml") : contentType
        let type = pathType.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed.subtracting(CharacterSet(charactersIn: "/"))) ?? "xml"
        h["Location"] = "https://\(r.headers["host"] ?? LocalIdentity.host)/sign/data/PKCS11/\(sessionID)/\(type)"
        h["sessionId"] = sessionID
        return LinkResponse(status: 201, headers: h)
    }

    private func purgeExpired() {
        sessions = sessions.filter { $0.value.created.timeIntervalSinceNow > -1800 }
    }

    /// Waits for the signature, as the original does. A result is returned once and only to the site that asked.
    private func collect(session id: String, origin: String, headers: [String: String], accept: String?) async -> LinkResponse {
        lock.lock()
        let session = sessions[id]
        if session?.origin == origin { sessions[id] = nil }
        lock.unlock()
        guard let session, session.origin == origin else { return refuse(404, "Unknown session", cors: headers) }
        switch await session.task.value {
        case .success(let data):
            activity?.update(session.eventID) { $0.outcome = .delivered }
            let encoded = data.base64EncodedString()
            return reply(accept: accept, json: ["base64File": encoded], xml: Data("<SignDataResponseModel><base64File>\(encoded)</base64File></SignDataResponseModel>".utf8), cors: headers)
        case .failure(let e):
            return refuse(400, Self.reason(for: e), cors: headers)
        }
    }

    private static func outcome(for error: Error) -> (WebsiteEvent.Outcome, WebsiteEvent.Reason?) {
        switch error as? SemnaError {
        case .refused(let why): return (why.contains("too long") ? .expired : .cancelled, nil)
        case .wrongPIN: return (.failed, .wrongPIN)
        case .pinLocked: return (.failed, .pinLocked)
        case .pukLocked: return (.failed, .pukLocked)
        case .tokenRemoved, .keyNotFound, .pkcs11: return (.failed, .token)
        case .timestampFailed: return (.failed, .timestamp)
        default: return (.failed, .other)
        }
    }

    /// Plain ASCII, because it travels in a header, and free of anything about the user's token.
    private static func reason(for error: Error) -> String {
        switch error as? SemnaError {
        case .wrongPIN: return "Invalid pin"
        case .pinLocked: return "Pin Locked"
        case .pukLocked: return "Puk Locked"
        case .tokenRemoved, .keyNotFound: return "card not found"
        case .refused: return "User cancelled"
        default: return "Operation failed"
        }
    }
}

/// Reads the two levels of a SignDataInputModel in XML. Entities and DTDs are refused outright.
final class SignXMLReader: NSObject, XMLParserDelegate {
    private var root: [String: Any] = [:]
    private var certificate: [String: Any] = [:]
    private var stack: [String] = []
    private var text = ""

    static func parse(_ data: Data) -> [String: Any]? {
        guard data.range(of: Data("<!DOCTYPE".utf8)) == nil, data.range(of: Data("<!ENTITY".utf8)) == nil else { return nil }
        let reader = SignXMLReader()
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = reader
        guard parser.parse() else { return nil }
        if !reader.certificate.isEmpty { reader.root["certificate"] = reader.certificate }
        return reader.root
    }

    // The byte check in `parse` misses a DOCTYPE written in UTF-16, which the parser still reads. Any declaration
    // stops the parse here, before an entity could be defined, let alone expanded.
    func parser(_ p: XMLParser, foundInternalEntityDeclarationWithName name: String, value: String?) { p.abortParsing() }
    func parser(_ p: XMLParser, foundExternalEntityDeclarationWithName name: String, publicID: String?, systemID: String?) { p.abortParsing() }
    func parser(_ p: XMLParser, foundUnparsedEntityDeclarationWithName name: String, publicID: String?, systemID: String?, notationName: String?) { p.abortParsing() }
    func parser(_ p: XMLParser, foundElementDeclarationWithName elementName: String, model: String) { p.abortParsing() }
    func parser(_ p: XMLParser, foundNotationDeclarationWithName name: String, publicID: String?, systemID: String?) { p.abortParsing() }
    func parser(_ p: XMLParser, foundAttributeDeclarationWithName attributeName: String, forElement elementName: String, type: String?, defaultValue: String?) { p.abortParsing() }

    func parser(_ p: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
        stack.append(name)
        text = ""
    }
    func parser(_ p: XMLParser, foundCharacters s: String) { text += s }
    func parser(_ p: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        defer { stack.removeLast() }
        guard !text.isEmpty else { return }
        if stack.count == 3, stack[1] == "certificate" { certificate[name] = text } else if stack.count == 2 { root[name] = text }
        text = ""
    }
}

/// HTTP/1.1 on loopback only. TLS is required in the app, and optional here so tests can reach the rules directly.
public final class BrowserLinkServer: @unchecked Sendable {
    public enum State: Equatable, Sendable { case starting, ready(UInt16), portBusy, failed(String), stopped }
    private let bridge: BrowserBridge
    private let queue = DispatchQueue(label: "semna.browserlink")
    private var listener: NWListener?
    public var onState: ((State) -> Void)?
    private static let maxHeader = 64 << 10

    public init(bridge: BrowserBridge) { self.bridge = bridge }

    public func start(port: UInt16, identity: SecIdentity?) throws {
        let parameters: NWParameters
        if let identity, let secIdentity = sec_identity_create(identity) {
            let tls = NWProtocolTLS.Options()
            sec_protocol_options_set_local_identity(tls.securityProtocolOptions, secIdentity)
            sec_protocol_options_set_min_tls_protocol_version(tls.securityProtocolOptions, .TLSv12)
            sec_protocol_options_add_tls_application_protocol(tls.securityProtocolOptions, "http/1.1")
            parameters = NWParameters(tls: tls)
        } else {
            parameters = NWParameters.tcp
        }
        // Bound to loopback, so nothing on the network can even attempt a connection.
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port) ?? .any)
        let l = try NWListener(using: parameters)
        l.stateUpdateHandler = { [weak self, weak l] state in
            switch state {
            case .ready: self?.onState?(.ready(l?.port?.rawValue ?? port))
            case .failed(let error):
                if case .posix(let code) = error, code == .EADDRINUSE { self?.onState?(.portBusy) } else { self?.onState?(.failed("\(error)")) }
            case .cancelled: self?.onState?(.stopped)
            default: break
            }
        }
        l.newConnectionHandler = { [weak self] connection in self?.accept(connection) }
        listener = l
        onState?(.starting)
        l.start(queue: queue)
    }

    public func stop() {
        listener?.cancel()
        listener = nil
    }

    private func accept(_ connection: NWConnection) {
        if case .hostPort(let host, _) = connection.endpoint {
            let text = "\(host)"
            guard text.hasPrefix("127.") || text == "::1" else { return connection.cancel() }
        }
        connection.start(queue: queue)
        // A slow or silent client must not hold a connection forever.
        queue.asyncAfter(deadline: .now() + 120) { [weak connection] in
            if let c = connection, c.state != .cancelled, !self.answering.contains(ObjectIdentifier(c)) { c.cancel() }
        }
        read(connection, buffer: Data())
    }

    private var answering = Set<ObjectIdentifier>()

    private func read(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [weak self] data, _, complete, error in
            guard let self else { return connection.cancel() }
            var next = buffer
            if let data { next.append(data) }
            do {
                if let request = try Self.parse(next) {
                    self.answering.insert(ObjectIdentifier(connection))
                    Task {
                        let response = await self.bridge.handle(request)
                        self.send(response, on: connection)
                    }
                } else if let head = try Self.parseHead(next), !self.bridge.admits(headers: head.headers) {
                    // A site that is not allowed (or a rebound host name) is answered as soon as its headers are in,
                    // without waiting for and holding up to 64 MB of body it has no business sending. The bridge
                    // refuses and records it exactly as it would with the body.
                    self.answering.insert(ObjectIdentifier(connection))
                    let refused = LinkRequest(method: head.method, path: String(head.target.prefix { $0 != "?" }), headers: head.headers)
                    Task {
                        let response = await self.bridge.handle(refused)
                        self.send(response, on: connection)
                    }
                } else if complete || error != nil {
                    connection.cancel()
                } else {
                    self.read(connection, buffer: next)
                }
            } catch {
                self.send(LinkResponse(status: 413), on: connection)
            }
        }
    }

    private func send(_ r: LinkResponse, on connection: NWConnection) {
        var head = "HTTP/1.1 \(r.status) \(Self.phrase(r.status))\r\nContent-Length: \(r.body.count)\r\nConnection: close\r\n"
        head += "X-Content-Type-Options: nosniff\r\nCache-Control: no-store\r\n"
        for (k, v) in r.headers.sorted(by: { $0.key < $1.key }) { head += "\(k): \(v.replacingOccurrences(of: "\r", with: "").replacingOccurrences(of: "\n", with: ""))\r\n" }
        head += "\r\n"
        connection.send(content: Data(head.utf8) + r.body, isComplete: true, completion: .contentProcessed { [weak self] _ in
            self?.queue.async { self?.answering.remove(ObjectIdentifier(connection)) }
            connection.cancel()
        })
    }

    private static func phrase(_ s: Int) -> String {
        switch s {
        case 200: "OK"; case 201: "Created"; case 400: "Bad Request"; case 401: "Unauthorized"; case 403: "Forbidden"
        case 404: "Not Found"; case 413: "Content Too Large"; case 429: "Too Many Requests"; default: "Status"
        }
    }

    struct TooLarge: Error {}

    /// The request line and headers, once they have arrived. The body may still be on its way.
    struct Head {
        let method: String
        let target: String
        let headers: [String: String]
        let bodyStart: Data.Index
        let length: Int
    }

    /// Returns the head once the blank line has arrived, nil while more is needed. Oversized or unusable input throws.
    static func parseHead(_ d: Data) throws -> Head? {
        guard let end = d.range(of: Data("\r\n\r\n".utf8)) else {
            if d.count > maxHeader { throw TooLarge() }
            return nil
        }
        guard d.distance(from: d.startIndex, to: end.lowerBound) <= maxHeader else { throw TooLarge() }
        let lines = String(decoding: d[d.startIndex..<end.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
        let first = lines.first?.split(separator: " ") ?? []
        guard first.count >= 2 else { throw TooLarge() }
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            headers[line[..<colon].lowercased()] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        // Without a chunked decoder here, refuse rather than misread the message boundaries.
        if headers["transfer-encoding"] != nil { throw TooLarge() }
        let length = Int(headers["content-length"] ?? "0") ?? -1
        guard length >= 0, length <= BrowserBridge.maxBody else { throw TooLarge() }
        return Head(method: String(first[0]), target: String(first[1]), headers: headers, bodyStart: end.upperBound, length: length)
    }

    /// Returns a request once it has fully arrived, nil while more is needed. Oversized input throws.
    static func parse(_ d: Data) throws -> LinkRequest? {
        guard let head = try parseHead(d), d.distance(from: head.bodyStart, to: d.endIndex) >= head.length else { return nil }
        let pieces = head.target.split(separator: "?", maxSplits: 1).map(String.init)
        var query: [String: String] = [:]
        if pieces.count > 1 {
            for pair in pieces[1].split(separator: "&") {
                // A pair such as "=" or "=x" has no name. Splitting it used to give an empty array, and indexing that
                // crashed the app: any web page could do it with fetch("https://127.0.0.1:<port>/?="), because this
                // runs before the origin is checked. Such pairs are now skipped.
                let kv = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
                guard let name = kv.first, !name.isEmpty else { continue }
                query[name] = kv.count > 1 ? kv[1].removingPercentEncoding ?? kv[1] : ""
            }
        }
        return LinkRequest(method: head.method, path: pieces.first ?? "/", query: query, headers: head.headers,
                           body: Data(d[head.bodyStart...].prefix(head.length)))
    }
}

/// A visible signature on a PDF a website sent whole. Websites send the complete document for PAdES, which is
/// why a stamp is possible at all. Other requests (XAdES data, sign-in challenges) have no page to put one on.
public struct WebsiteStamp: Sendable, Equatable {
    public var pageIndex: Int
    /// In PDF user space of that page.
    public var rect: CGRect
    public var content: StampContent
    public init(pageIndex: Int, rect: CGRect, content: StampContent) {
        self.pageIndex = pageIndex; self.rect = rect; self.content = content
    }
}

/// Produces the signed bytes for a browser request.
public enum BrowserSigning {
    /// `stamp` is only used for PDFs, and only when the user asked for one. Without it the signature is invisible,
    /// as MoldSign's is.
    public static func sign(_ r: BrowserSignRequest, signer: TokenSigner, chain: [Certificate], timestampServer: String?, reason: String,
                            stamp: WebsiteStamp? = nil, progress: SigningProgress? = nil) throws -> Data {
        let stamper: ((Data) throws -> Data)? = timestampServer.map { server in
            { try Timestamp.fetch(digest: HashAlgorithm.sha256.hash($0), server: server) }
        }
        if r.isPDF {
            var options = PDFSignOptions(reason: reason, location: "")
            options.timestampServer = timestampServer
            options.progress = progress
            if let stamp {
                options.pageIndex = stamp.pageIndex
                options.rect = stamp.rect
                options.stamp = stamp.content
            }
            // MoldSign adds long-term data to every PAdES-T signature.
            if timestampServer != nil { options.longTerm = RevocationCollector() }
            return try PDFSigner.sign(r.data, signer: signer, chain: chain, options: options)
        }
        let packaging: XAdES.Packaging = r.signatureType.caseInsensitiveCompare("Detached") == .orderedSame ? .detached : .embedded
        return try XAdES.sign(files: [XAdESFile(name: "signData_1001_src.tmp", data: r.data)], packaging: packaging, signer: signer, algorithm: r.signingAlgorithm, timestamp: stamper,
                              validation: r.wantsCompleteReferences ? RevocationCollector() : nil, progress: progress)
    }
}
