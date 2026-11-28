import Foundation

/// A `semna://` link from another app, a script or Finder. A link only ever opens a screen with files on it.
/// Signing still happens in the app, after the person has looked at the document and typed the PIN.
///
///     semna://sign?file=/path/a.pdf&file=/path/b.pdf
///     semna://verify?file=/path/contract.pdf
///     semna://history
public enum AppLink: Equatable, Sendable {
    case sign([URL])
    case verify(URL)
    case history

    public static let scheme = "semna"
    /// A batch larger than this is far beyond anything the screens are built for, so the link is refused.
    public static let maxFiles = 200

    public enum Problem: Error, Equatable, Sendable {
        case notASemnaLink
        case unknownAction(String)
        case noFile
        case tooManyFiles
        /// Only absolute paths on this Mac, or `file://` URLs without a host.
        case notALocalPath(String)
        case notAFile(String)
    }

    public static func isAppLink(_ url: URL) -> Bool { url.scheme?.lowercased() == scheme }

    /// Reads a link and checks every file it names. Fails rather than guessing.
    public static func parse(_ url: URL, fileManager: FileManager = .default) throws -> AppLink {
        guard isAppLink(url), let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { throw Problem.notASemnaLink }
        // `semna://sign?…` carries the action as the host, `semna:sign?…` as the path.
        let action = (parts.host ?? parts.path.split(separator: "/").first.map(String.init) ?? "").lowercased()
        let values = (parts.queryItems ?? []).filter { $0.name == "file" }.map { $0.value ?? "" }
        switch action {
        case "sign":
            guard !values.isEmpty else { throw Problem.noFile }
            guard values.count <= maxFiles else { throw Problem.tooManyFiles }
            var files: [URL] = []
            for v in values {
                let f = try localFile(v, fileManager: fileManager)
                if !files.contains(f) { files.append(f) }
            }
            return .sign(files)
        case "verify":
            guard let only = values.first else { throw Problem.noFile }
            guard values.count == 1 else { throw Problem.tooManyFiles }
            return .verify(try localFile(only, fileManager: fileManager))
        case "history":
            return .history
        default:
            throw Problem.unknownAction(action)
        }
    }

    /// The link that opens the same screen. Used to hand a request from Shortcuts to the app window.
    public var url: URL {
        var parts = URLComponents()
        parts.scheme = Self.scheme
        switch self {
        case .sign(let files):
            parts.host = "sign"
            parts.queryItems = files.map { URLQueryItem(name: "file", value: $0.path) }
        case .verify(let file):
            parts.host = "verify"
            parts.queryItems = [URLQueryItem(name: "file", value: file.path)]
        case .history:
            parts.host = "history"
        }
        // URLComponents leaves "+" alone, which some readers take for a space.
        parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return parts.url!
    }

    /// An existing, readable regular file named by an absolute path, after resolving "." and "..".
    /// Folders and devices such as /dev/zero are refused.
    static func localFile(_ value: String, fileManager: FileManager) throws -> URL {
        guard !value.isEmpty, !value.contains("\0") else { throw Problem.notALocalPath(value) }
        let url: URL
        if value.hasPrefix("/") {
            url = URL(fileURLWithPath: value)
        } else if let u = URL(string: value), u.isFileURL, (u.host ?? "").isEmpty || u.host == "localhost", u.path.hasPrefix("/") {
            url = URL(fileURLWithPath: u.path)
        } else {
            throw Problem.notALocalPath(value)
        }
        let file = url.standardizedFileURL
        let target = file.resolvingSymlinksInPath().path
        guard let type = try? fileManager.attributesOfItem(atPath: target)[.type] as? FileAttributeType, type == .typeRegular,
              fileManager.isReadableFile(atPath: target) else { throw Problem.notAFile(file.path) }
        return file
    }
}
