import Darwin
import Foundation
import SemnaCore

/// A failure a model can act on, returned as a tool result with isError rather than a protocol error.
public struct ToolError: Error {
    public let kind: String
    public let message: String
    public init(_ kind: String, _ message: String) { self.kind = kind; self.message = message }
}

/// The folders the operator shared with the MCP server, by name. Every file the server touches is reached
/// through `resolve`, which keeps it inside one of them.
public struct RootSet: Sendable {
    public struct Root: Sendable {
        public let name: String
        /// Canonical path with every link resolved, without a trailing slash.
        public let path: String
    }

    public let roots: [Root]
    public let maxFileSize: Int

    public static let defaultMaxFileSize = 32 << 20

    /// `specs` are `name=/absolute/folder`.
    public init(specs: [String], maxFileSize: Int = RootSet.defaultMaxFileSize) throws {
        var out: [Root] = []
        for spec in specs {
            guard let eq = spec.firstIndex(of: "=") else { throw CLIError.usage("--root needs name=/absolute/folder, got \(spec)") }
            let name = String(spec[..<eq]), path = String(spec[spec.index(after: eq)...])
            guard Self.validName(name) else {
                throw CLIError.usage("Root name '\(name)' must be 1-64 letters, digits, '.', '_' or '-', starting with a letter or digit.")
            }
            guard !out.contains(where: { $0.name == name }) else { throw CLIError.usage("Root name '\(name)' is given twice.") }
            guard path.hasPrefix("/") else { throw CLIError.usage("Root '\(name)' must be an absolute path: \(path)") }
            guard let real = Self.realPath(path) else { throw CLIError.usage("Root '\(name)' does not exist: \(path)") }
            var st = stat()
            guard stat(real, &st) == 0, (st.st_mode & S_IFMT) == S_IFDIR else { throw CLIError.usage("Root '\(name)' is not a folder: \(path)") }
            guard real != "/" else { throw CLIError.usage("Root '\(name)' cannot be the whole disk.") }
            out.append(Root(name: name, path: real))
        }
        roots = out
        self.maxFileSize = maxFileSize
    }

    static func validName(_ s: String) -> Bool {
        guard (1...64).contains(s.count), let first = s.unicodeScalars.first, CharacterSet.alphanumerics.contains(first), first.isASCII else { return false }
        return s.unicodeScalars.allSatisfy { $0.isASCII && (CharacterSet.alphanumerics.contains($0) || "._-".unicodeScalars.contains($0)) }
    }

    static func realPath(_ p: String) -> String? {
        guard let c = realpath(p, nil) else { return nil }
        defer { free(c) }
        return String(cString: c)
    }

    /// Checks a relative path and returns the canonical file it names, which must be a regular file
    /// inside the root. Absolute paths, `..`, links leading out of the root, folders and special files are refused.
    public func resolve(root name: String, path: String) throws -> String {
        guard let root = roots.first(where: { $0.name == name }) else {
            throw ToolError("unknown_root", "No root named '\(name)'. Available: \(roots.map(\.name).joined(separator: ", ")).")
        }
        guard !path.isEmpty, path.utf8.count <= 1024, !path.contains("\0") else { throw ToolError("bad_path", "The path is empty or too long.") }
        guard !path.hasPrefix("/"), !path.hasPrefix("~") else { throw ToolError("bad_path", "Give a path relative to the root, not an absolute one.") }
        let parts = path.split(separator: "/", omittingEmptySubsequences: true)
        guard !parts.isEmpty, !parts.contains("..") else { throw ToolError("bad_path", "'..' is not allowed in paths.") }
        let joined = root.path + "/" + parts.joined(separator: "/")
        guard let real = Self.realPath(joined) else { throw ToolError("not_found", "No such file: \(name):\(path)") }
        guard real.hasPrefix(root.path + "/") else {
            throw ToolError("outside_root", "\(name):\(path) leads outside the shared folder.")
        }
        var st = stat()
        guard lstat(real, &st) == 0 else { throw ToolError("not_found", "No such file: \(name):\(path)") }
        guard (st.st_mode & S_IFMT) == S_IFREG else { throw ToolError("not_a_file", "\(name):\(path) is not a regular file.") }
        return real
    }

    /// Opens a resolved file without following links and checks it again on the open descriptor, so a file
    /// swapped in between cannot be read. Files with several hard links are refused: another name for the
    /// same file could live outside the root.
    public func read(root name: String, path: String) throws -> (path: String, data: Data) {
        let real = try resolve(root: name, path: path)
        let fd = open(real, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard fd >= 0 else { throw ToolError("unreadable", "Cannot open \(name):\(path).") }
        defer { close(fd) }
        var st = stat()
        guard fstat(fd, &st) == 0, (st.st_mode & S_IFMT) == S_IFREG else { throw ToolError("not_a_file", "\(name):\(path) is not a regular file.") }
        guard st.st_nlink == 1 else { throw ToolError("hard_link", "\(name):\(path) has several hard links and is refused.") }
        guard st.st_size <= off_t(maxFileSize) else {
            throw ToolError("too_large", "\(name):\(path) is larger than the \(maxFileSize >> 20) MiB limit.")
        }
        // Re-check the canonical path now that the file is open.
        guard let again = Self.realPath(real), again == real, again.hasPrefix((roots.first { $0.name == name }?.path ?? "\0") + "/") else {
            throw ToolError("outside_root", "\(name):\(path) changed while it was opened.")
        }
        do {
            return (real, try Files.readOpen(fd, name: "\(name):\(path)", limit: maxFileSize))
        } catch let e as CLIError {
            throw ToolError("unreadable", e.message)
        }
    }

    /// The root-relative folder part of a path, for finding a detached signature's original beside it.
    static func sibling(of path: String, named name: String) -> String? {
        guard !name.isEmpty, !name.contains("/"), name != "..", name != "." else { return nil }
        let parts = path.split(separator: "/", omittingEmptySubsequences: true).dropLast()
        return (parts + [Substring(name)]).joined(separator: "/")
    }
}
