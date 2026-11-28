import Foundation

/// The websites allowed to ask for a signature. Every entry is one exact https origin.
public enum AllowedSites {
    /// Well-known production https sites, mostly from MoldSign's signed allowlist. Offered as suggestions, never trusted by default.
    public static let suggestions = [
        "https://business-sso.maib.md",
        "https://mpass.gov.md", "https://edocs.gov.md", "https://moldlis.asp.gov.md", "https://patrimoniu-gov.md",
        "https://smaedc.cadastru.md", "https://efactura.e-cont.md", "https://my.e-cont.md", "https://bic.infodebit.md",
        "https://dms.md", "https://dms.moldovagaz.md", "https://bussiness.maib.md", "https://yoda.maib.md",
        "https://online.energbank.com", "https://elo.w.mcb.md", "https://isign.w.mcb.md",
        "https://sgre.mcb.md", "https://sgre.micb.md", "https://sgre.w.mcb.md",
        "https://docsign.esempla.ml", "https://delivery-moldlis.sinergise.com",
    ]

    public enum Rejection: Error, Equatable, Sendable { case notHTTPS, wildcard, notAWebsite }

    /// Turns what the user typed into an exact origin, the same form browsers send, or says why it can't be allowed.
    public static func normalize(_ input: String) -> Result<String, Rejection> {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.contains("*") { return .failure(.wildcard) }
        // A bare name means the secure site. An explicit http:// is a choice to refuse, not to quietly upgrade.
        if !text.contains("://") { text = "https://" + text }
        guard let c = URLComponents(string: text), let scheme = c.scheme?.lowercased() else { return .failure(.notAWebsite) }
        guard scheme == "https" else { return .failure(.notHTTPS) }
        // Credentials in a URL are a classic way to disguise the real host.
        guard c.user == nil, c.password == nil, let rawHost = c.host, !rawHost.isEmpty else { return .failure(.notAWebsite) }
        let host = rawHost.lowercased()
        let isLocal = host == "localhost" || host.hasSuffix(".localhost") || host.hasSuffix(".local") || host == LocalIdentity.host
        let isAddress = host.allSatisfy { $0.isNumber || $0 == "." || $0 == ":" } || host.contains(":")
        guard !isLocal, !isAddress, host.contains("."), !host.hasPrefix("."), !host.hasSuffix("."),
              host.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "-") }) else { return .failure(.notAWebsite) }
        if let port = c.port, port != 443 { return .success("https://\(host):\(port)") }
        return .success("https://\(host)")
    }
}
