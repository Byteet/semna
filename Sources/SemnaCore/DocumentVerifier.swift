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
            if detached, content == nil { content = readSibling(file.deletingPathExtension()) }
            return Outcome(reports: try CAdES.verify(data, detachedContent: content, contentName: name, trust: store, checkRevocation: checkRevocation), carriesContent: !detached)
        }
        var files = provided
        for name in (try? XAdES.externalFiles(in: data)) ?? [] where files[name] == nil {
            let sibling = file.deletingLastPathComponent().appendingPathComponent(name)
            if let d = readSibling(sibling) { files[name] = d }
        }
        return Outcome(reports: try XAdES.verify(data, files: files, trust: store, checkRevocation: checkRevocation), carriesContent: false)
    }

    /// Largest file read from beside a signature: the same ceiling the command-line tool uses for inputs.
    public static let maxSiblingSize = 512 << 20

    /// A file beside the signature, only when it is safe to read: a regular file of sane size that stays in the
    /// signature's folder. The name comes from the signature, so it is untrusted. Data(contentsOf:) followed a link
    /// to any file on the Mac and read a file of any size into memory whole. FIFOs, devices and sockets are refused
    /// before reading, and opened non-blocking, so none of them can stall the Verify screen. Anything refused counts
    /// as not found, so the signature is reported incomplete.
    static func readSibling(_ url: URL, limit: Int = maxSiblingSize) -> Data? {
        let folder = url.deletingLastPathComponent().path
        guard let realFolder = realPath(folder), let real = realPath(url.path),
              (real as NSString).deletingLastPathComponent == realFolder else { return nil }
        // O_NONBLOCK so that a FIFO swapped in after the check cannot block the open; O_NOFOLLOW for a link
        // swapped in after realpath.
        let fd = open(real, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        var st = stat()
        guard fstat(fd, &st) == 0, (st.st_mode & S_IFMT) == S_IFREG, st.st_size >= 0, st.st_size <= off_t(limit) else { return nil }
        var data = Data(count: Int(st.st_size))
        var done = 0
        let ok = data.withUnsafeMutableBytes { raw -> Bool in
            while done < raw.count {
                let n = read(fd, raw.baseAddress! + done, raw.count - done)
                if n < 0, errno == EINTR { continue }
                if n <= 0 { return false }
                done += n
            }
            return true
        }
        return ok ? data : nil
    }

    private static func realPath(_ p: String) -> String? {
        guard let c = realpath(p, nil) else { return nil }
        defer { free(c) }
        return String(cString: c)
    }
}
