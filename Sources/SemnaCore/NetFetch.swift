import CFNetwork
import Foundation

/// How outbound requests leave this Mac: a proxy set in Semna, else the system's, else direct.
public struct ProxySettings: Equatable, Sendable {
    public let host: String
    public let port: Int
    public init(host: String, port: Int) { self.host = host; self.port = port }

    public static var current: ProxySettings? {
        let d = UserDefaults.standard
        if d.bool(forKey: "proxyEnabled"), let host = d.string(forKey: "proxyHost"), !host.isEmpty {
            let port = d.integer(forKey: "proxyPort")
            return ProxySettings(host: host, port: port > 0 ? port : 8080)
        }
        guard let system = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any],
              (system[kCFNetworkProxiesHTTPEnable as String] as? Int) == 1,
              let host = system[kCFNetworkProxiesHTTPProxy as String] as? String, !host.isEmpty else { return nil }
        return ProxySettings(host: host, port: (system[kCFNetworkProxiesHTTPPort as String] as? Int) ?? 8080)
    }
}

/// One HTTP exchange. Plain http uses a direct socket, because URLSession was seen moving such requests to port 443.
public enum NetFetch {
    public struct Reply { public let status: Int; public let headers: [String: String]; public let body: Data }
    public enum Failure: Error { case connection(String), invalid(String) }

    public static let transientCodes: Set<Int> = [
        NSURLErrorCannotConnectToHost, NSURLErrorNetworkConnectionLost, NSURLErrorTimedOut,
        NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed,
    ]

    public static func send(method: String = "POST", url: URL, body: Data? = nil, headers: [String: String] = [:], timeout: TimeInterval = 15, limit: Int = 2 << 20,
                            configuration given: URLSessionConfiguration = .ephemeral) throws -> Reply {
        var configuration = given
        if url.scheme?.lowercased() == "http" {
            do {
                let r = try PlainHTTP.send(method: method, url: url, body: body, headers: headers, timeout: timeout, limit: limit, proxy: ProxySettings.current)
                return Reply(status: r.status, headers: r.headers, body: r.body)
            } catch PlainHTTP.Failure.connection(let why) {
                throw Failure.connection(why)
            } catch PlainHTTP.Failure.protocolError(let why) {
                throw Failure.invalid(why)
            }
        }
        var http = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        http.httpMethod = method
        http.httpBody = body
        for (k, v) in headers { http.setValue(v, forHTTPHeaderField: k) }
        // URLSession already follows the system's proxy. A proxy set in Semna has to be handed to it.
        let d = UserDefaults.standard
        if d.bool(forKey: "proxyEnabled"), let proxy = ProxySettings.current, let copy = configuration.copy() as? URLSessionConfiguration {
            copy.connectionProxyDictionary = [
                kCFNetworkProxiesHTTPSEnable as String: 1, kCFNetworkProxiesHTTPSProxy as String: proxy.host, kCFNetworkProxiesHTTPSPort as String: proxy.port,
            ]
            configuration = copy
        }
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        final class Box: @unchecked Sendable { var data: Data?; var response: HTTPURLResponse?; var error: NSError? }
        let box = Box()
        let done = DispatchSemaphore(value: 0)
        session.dataTask(with: http) { d, r, e in
            box.data = d; box.response = r as? HTTPURLResponse; box.error = e as NSError?
            done.signal()
        }.resume()
        done.wait()
        if let e = box.error {
            let why = "\(e.localizedDescription) (\(e.code))"
            throw transientCodes.contains(e.code) ? Failure.connection(why) : Failure.invalid(why)
        }
        var lowered: [String: String] = [:]
        for (k, v) in box.response?.allHeaderFields ?? [:] { lowered["\(k)".lowercased()] = "\(v)" }
        guard (box.data?.count ?? 0) <= limit else { throw Failure.invalid("reply is too large") }
        return Reply(status: box.response?.statusCode ?? 0, headers: lowered, body: box.data ?? Data())
    }

    /// A GET that follows a couple of redirects, for certificate revocation lists.
    public static func get(_ url: URL, timeout: TimeInterval = 20, limit: Int = 32 << 20) throws -> Data {
        var current = url
        for _ in 0..<3 {
            let r = try send(method: "GET", url: current, timeout: timeout, limit: limit)
            if (300...399).contains(r.status), let next = r.headers["location"].flatMap({ URL(string: $0, relativeTo: current)?.absoluteURL }),
               ["http", "https"].contains(next.scheme?.lowercased() ?? "") {
                current = next
                continue
            }
            guard r.status == 200 else { throw Failure.invalid("HTTP \(r.status)") }
            return r.body
        }
        throw Failure.invalid("too many redirects")
    }
}
