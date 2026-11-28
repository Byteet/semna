import Foundation

/// Checks the signatures in one file of any kind Semna reads: a signed PDF, a .p7s/.p7m signature or an XAdES file.
/// The Verify screen and the Shortcuts action both go through here, so they always agree.
public enum DocumentVerifier {
    public struct Outcome: Sendable {
        public let reports: [SignatureReport]
        /// A CAdES file that carries the signed document inside it, which can be saved out.
        public let carriesContent: Bool
    }

    /// - Parameter provided: files a detached signature covers, by name. Files sitting beside the signature
    ///   under the expected name are found by themselves.
    public static func verify(file: URL, provided: [String: Data] = [:], trust store: TrustStore, checkRevocation: Bool) throws -> Outcome {
        let data = try Data(contentsOf: file)
        if data.prefix(1024).range(of: Data("%PDF-".utf8)) != nil {
            return Outcome(reports: try PDFVerifier.verify(data, trust: store, checkRevocation: checkRevocation), carriesContent: false)
        }
        if CAdES.looksLikeSignature(data) {
            let detached = try CAdES.isDetached(data)
            // A detached .p7s usually sits beside the file it covers, under the same name.
            let name = file.deletingPathExtension().lastPathComponent
            var content = provided[name]
            if detached, content == nil { content = try? Data(contentsOf: file.deletingPathExtension()) }
            return Outcome(reports: try CAdES.verify(data, detachedContent: content, contentName: name, trust: store, checkRevocation: checkRevocation), carriesContent: !detached)
        }
        var files = provided
        for name in (try? XAdES.externalFiles(in: data)) ?? [] where files[name] == nil {
            let sibling = file.deletingLastPathComponent().appendingPathComponent(name)
            if let d = try? Data(contentsOf: sibling) { files[name] = d }
        }
        return Outcome(reports: try XAdES.verify(data, files: files, trust: store, checkRevocation: checkRevocation), carriesContent: false)
    }
}
