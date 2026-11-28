import Foundation

/// Keeps a copy of every signed file in one folder the user chose, for example a synced archive. The original and
/// the signed file stay where they are, and nothing in the folder is ever replaced: a name already taken gets a
/// number, as in "contract-signed-2.pdf".
public enum SignedCopies {
    /// Copies `file` into `folder` and returns the copy. Returns nil, and copies nothing, when the file already
    /// lives in that folder, because the user saved it there.
    @discardableResult
    public static func copy(_ file: URL, into folder: URL, fileManager fm: FileManager = .default) throws -> URL? {
        let source = file.standardizedFileURL.resolvingSymlinksInPath()
        let target = folder.standardizedFileURL.resolvingSymlinksInPath()
        if source.deletingLastPathComponent().path == target.path { return nil }
        var isFolder: ObjCBool = false
        guard fm.fileExists(atPath: target.path, isDirectory: &isFolder), isFolder.boolValue else {
            // A system error, so macOS words it in the person's own language.
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: target.path])
        }
        // copyItem refuses an existing destination, so a race with another writer fails instead of overwriting.
        for _ in 0..<5 {
            let destination = freeName(for: source.lastPathComponent, in: target, fileManager: fm)
            do {
                try fm.copyItem(at: source, to: destination)
                return destination
            } catch CocoaError.fileWriteFileExists {
                continue
            }
        }
        throw CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey: target.path])
    }

    /// "name.ext", then "name-2.ext", "name-3.ext" and so on, the first that does not exist yet.
    public static func freeName(for name: String, in folder: URL, fileManager fm: FileManager = .default) -> URL {
        let ext = (name as NSString).pathExtension
        let base = (name as NSString).deletingPathExtension
        var candidate = folder.appendingPathComponent(name)
        var n = 2
        while fm.fileExists(atPath: candidate.path) {
            candidate = folder.appendingPathComponent(ext.isEmpty ? "\(base)-\(n)" : "\(base)-\(n).\(ext)")
            n += 1
        }
        return candidate
    }
}
