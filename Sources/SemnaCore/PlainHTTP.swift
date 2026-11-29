import Foundation
import Network

/// Minimal HTTP/1.1 POST over a plain TCP connection.
///
/// Used for http:// timestamp servers because URLSession was observed upgrading such requests to port 443 on
/// macOS 27, and the national server only listens on port 80. Plain HTTP is acceptable for RFC 3161: the reply is
/// a signed token that `Timestamp.parseResponse` binds to our digest and nonce.
enum PlainHTTP {
    struct Response { let status: Int; let headers: [String: String]; let body: Data }
    enum Failure: Error { case connection(String), protocolError(String) }
    private static let defaultLimit = 2 << 20

    static func post(url: URL, body: Data, headers: [String: String], timeout: TimeInterval) throws -> Response {
        try send(method: "POST", url: url, body: body, headers: headers, timeout: timeout, limit: defaultLimit, proxy: nil)
    }

    static func send(method: String, url: URL, body: Data?, headers: [String: String], timeout: TimeInterval, limit: Int, proxy: ProxySettings?) throws -> Response {
        guard let targetHost = url.host, !targetHost.isEmpty else { throw Failure.protocolError("bad server address") }
        let isLoopback = targetHost == "127.0.0.1" || targetHost == "localhost"
        let via = isLoopback ? nil : proxy
        let host = via?.host ?? targetHost
        // Addresses come from certificates (CRL and OCSP links) and settings. UInt16(_:) traps on a port such as
        // 99999 or -1; UInt16(exactly:) refuses it.
        guard let number = UInt16(exactly: via?.port ?? url.port ?? 80), let port = NWEndpoint.Port(rawValue: number) else {
            throw Failure.protocolError("bad port")
        }
        var path = URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedPath ?? "/"
        if path.isEmpty { path = "/" }
        if let query = url.query(percentEncoded: true) { path += "?\(query)" }
        var hostHeader = targetHost
        if let p = url.port, p != 80 { hostHeader += ":\(p)" }
        // Through a proxy the request line names the whole address.
        let target = via == nil ? path : "http://\(hostHeader)\(path)"
        var head = "\(method) \(target) HTTP/1.1\r\nHost: \(hostHeader)\r\nConnection: close\r\n"
        if let body { head += "Content-Length: \(body.count)\r\n" }
        for (k, v) in headers.sorted(by: { $0.key < $1.key }) { head += "\(k): \(v)\r\n" }
        head += "\r\n"
        let request = Data(head.utf8) + (body ?? Data())

        final class State: @unchecked Sendable {
            let lock = NSLock()
            var buffer = Data()
            var failure: Failure?
            var finished = false
            let done = DispatchSemaphore(value: 0)
            func finish(_ f: Failure? = nil) {
                lock.lock(); defer { lock.unlock() }
                guard !finished else { return }
                finished = true
                failure = f
                done.signal()
            }
        }
        let state = State()
        let connection = NWConnection(host: NWEndpoint.Host(host), port: port, using: .tcp)
        let queue = DispatchQueue(label: "semna.plainhttp")

        func receive() {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, isComplete, error in
                // The buffer is read by the waiting thread once `done` is signalled, which a state change can do
                // while a receive is still running here, so it is only touched under the lock.
                state.lock.lock()
                if let data { state.buffer.append(data) }
                let tooLarge = state.buffer.count > limit
                let arrived = !tooLarge && Self.isComplete(state.buffer)
                state.lock.unlock()
                if tooLarge { return state.finish(.protocolError("reply is too large")) }
                if isComplete || arrived { return state.finish() }
                if let error { return state.finish(.connection("\(error)")) }
                receive()
            }
        }
        connection.stateUpdateHandler = { s in
            switch s {
            case .ready:
                connection.send(content: request, completion: .contentProcessed { error in
                    if let error { state.finish(.connection("\(error)")) } else { receive() }
                })
            // .waiting is how a refused or unreachable connection first reports, and it would otherwise sit until the timeout.
            case .waiting(let error), .failed(let error):
                state.finish(.connection("\(error)"))
            default:
                break
            }
        }
        connection.start(queue: queue)
        let timedOut = state.done.wait(timeout: .now() + timeout) == .timedOut
        connection.cancel()
        if timedOut { throw Failure.connection("timed out") }
        state.lock.lock()
        let failure = state.failure, buffer = state.buffer
        state.lock.unlock()
        if let f = failure { throw f }
        return try parse(buffer)
    }

    private static func headerEnd(_ d: Data) -> Range<Data.Index>? { d.range(of: Data("\r\n\r\n".utf8)) }

    /// True when a Content-Length body has fully arrived, so we need not wait for the server to close.
    private static func isComplete(_ d: Data) -> Bool {
        guard let end = headerEnd(d), let parsed = try? parseHead(d[d.startIndex..<end.lowerBound]),
              let length = parsed.headers["content-length"].flatMap({ Int($0) }) else { return false }
        return d.distance(from: end.upperBound, to: d.endIndex) >= length
    }

    private static func parseHead(_ head: Data) throws -> (status: Int, headers: [String: String]) {
        let lines = String(decoding: head, as: UTF8.self).components(separatedBy: "\r\n")
        let parts = lines.first?.split(separator: " ") ?? []
        guard parts.count >= 2, parts[0].hasPrefix("HTTP/"), let status = Int(parts[1]) else {
            throw Failure.protocolError("not an HTTP reply")
        }
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            headers[line[..<colon].lowercased()] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        return (status, headers)
    }

    static func parse(_ d: Data) throws -> Response {
        guard let end = headerEnd(d) else {
            throw d.isEmpty ? Failure.connection("the server closed the connection without replying") : Failure.protocolError("incomplete reply")
        }
        let head = try parseHead(d[d.startIndex..<end.lowerBound])
        var body = Data(d[end.upperBound...])
        if head.headers["transfer-encoding"]?.lowercased().contains("chunked") == true {
            body = try dechunk(body)
        } else if let length = head.headers["content-length"].flatMap({ Int($0) }) {
            // A negative length used to reach prefix(_:), which traps.
            guard length >= 0 else { throw Failure.protocolError("bad Content-Length") }
            guard body.count >= length else { throw Failure.protocolError("reply was cut short") }
            body = body.prefix(length)
        }
        return Response(status: head.status, headers: head.headers, body: Data(body))
    }

    private static func dechunk(_ input: Data) throws -> Data {
        var out = Data()
        var pos = input.startIndex
        let crlf = Data("\r\n".utf8)
        while true {
            guard let lineEnd = input.range(of: crlf, in: pos..<input.endIndex) else { throw Failure.protocolError("bad chunked reply") }
            let sizeText = String(decoding: input[pos..<lineEnd.lowerBound], as: UTF8.self).split(separator: ";").first ?? ""
            guard let size = Int(sizeText.trimmingCharacters(in: .whitespaces), radix: 16), size >= 0 else { throw Failure.protocolError("bad chunk size") }
            if size == 0 { return out }
            let start = lineEnd.upperBound
            // Compared without computing size + 2, which a chunk size near Int.max (a hostile server or a
            // tampering network, as this is plain http) would overflow.
            guard input.distance(from: start, to: input.endIndex) - size >= 2 else { throw Failure.protocolError("chunked reply was cut short") }
            out.append(input[start..<(start + size)])
            pos = start + size + 2
        }
    }
}
