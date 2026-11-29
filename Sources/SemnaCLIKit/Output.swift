import Foundation
import SemnaCore

/// Where a command writes. Tests capture both streams; the real tool uses stdout and stderr.
public final class Console: @unchecked Sendable {
    public var out: (String) -> Void
    public var err: (String) -> Void
    public init(out: @escaping (String) -> Void, err: @escaping (String) -> Void) { self.out = out; self.err = err }

    public static let standard = Console(
        out: { s in _ = StandardStream.write(s + "\n", to: STDOUT_FILENO) },
        err: { s in _ = StandardStream.write(s + "\n", to: STDERR_FILENO) })
}

/// Writes to a standard stream and reports failure instead of raising.
///
/// FileHandle.write raises an Objective-C exception when the reader has gone (EPIPE, with SIGPIPE ignored as
/// main.swift does), which aborted the process: `semna verify x | head -c1`, or an MCP client quitting mid-reply.
public enum StandardStream {
    /// False once the stream is closed or fails; the caller should stop writing.
    @discardableResult
    public static func write(_ text: String, to fd: Int32) -> Bool {
        let bytes = Array(text.utf8)
        var done = 0
        while done < bytes.count {
            let n = bytes.withUnsafeBytes { Darwin.write(fd, $0.baseAddress! + done, bytes.count - done) }
            if n < 0, errno == EINTR { continue }
            if n <= 0 { return false }
            done += n
        }
        return true
    }
}

public enum JSON {
    /// Serialises with stable key order. `pretty` for people, compact for line-based protocols.
    public static func string(_ value: Any, pretty: Bool = true) -> String {
        var options: JSONSerialization.WritingOptions = [.sortedKeys, .withoutEscapingSlashes]
        if pretty { options.insert(.prettyPrinted) }
        guard JSONSerialization.isValidJSONObject(value), let data = try? JSONSerialization.data(withJSONObject: value, options: options) else {
            return "{}"
        }
        return String(decoding: data, as: UTF8.self)
    }

    public static func parse(_ text: String) -> Any? {
        try? JSONSerialization.jsonObject(with: Data(text.utf8), options: [.fragmentsAllowed])
    }
}

enum Format {
    static func iso(_ d: Date?) -> Any {
        guard let d else { return NSNull() }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        f.timeZone = TimeZone(identifier: "UTC")
        return f.string(from: d)
    }

    static func isoString(_ d: Date) -> String { iso(d) as? String ?? "" }

    static func keyUsage(_ c: Certificate) -> [String] {
        var out: [String] = []
        if c.keyUsage.contains(.digitalSignature) { out.append("digitalSignature") }
        if c.keyUsage.contains(.nonRepudiation) { out.append("nonRepudiation") }
        if c.keyUsage.contains(.keyEncipherment) { out.append("keyEncipherment") }
        if c.keyUsage.contains(.dataEncipherment) { out.append("dataEncipherment") }
        if c.keyUsage.contains(.keyCertSign) { out.append("keyCertSign") }
        return out
    }

    static func ekuName(_ oid: String) -> String {
        switch oid {
        case "1.3.6.1.5.5.7.3.1": "serverAuth"
        case "1.3.6.1.5.5.7.3.2": "clientAuth"
        case "1.3.6.1.5.5.7.3.4": "emailProtection"
        case "1.3.6.1.5.5.7.3.8": "timeStamping"
        case "1.3.6.1.5.5.7.3.9": "OCSPSigning"
        default: oid
        }
    }

    /// Public certificate data. `personal` adds the subject serial number (in Moldova usually the IDNP) and
    /// e-mail, which the MCP server never hands to a model.
    static func certificate(_ c: Certificate, personal: Bool = true) -> [String: Any] {
        var d: [String: Any] = [
            "sha256": c.sha256.hex,
            "common_name": c.subject.commonName ?? NSNull(),
            "organization": c.subject.organization ?? NSNull(),
            "issuer": c.issuer.commonName ?? c.issuer.rfc2253,
            "not_before": iso(c.notBefore),
            "not_after": iso(c.notAfter),
            "expired": c.isExpired,
            "days_until_expiry": c.daysUntilExpiry(),
            "key_usage": keyUsage(c),
            "extended_key_usage": c.extendedKeyUsage.map(ekuName),
            "can_sign": c.canSign && !c.keyUsage.contains(.keyCertSign),
            "can_decrypt": c.canDecrypt && !c.keyUsage.contains(.keyCertSign),
            "is_ca": c.keyUsage.contains(.keyCertSign),
            "key": c.isRSA ? "RSA \(c.keyBits)" : "other",
        ]
        if personal {
            d["subject"] = c.subject.rfc2253
            d["serial"] = c.serialHex
            d["subject_serial_number"] = c.subject.serialNumber ?? NSNull()
            d["email"] = c.subject.email ?? NSNull()
        }
        return d
    }
}
