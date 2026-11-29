import Darwin
import Foundation

/// Writes files that never replace an existing one, even one that appears while Semna is writing.
///
/// Checking for a free name and then writing with `.atomic` leaves a gap: a file created in between is silently
/// replaced by the rename. Here the data goes to a temporary file created with O_EXCL in the same folder, and is
/// moved into place with an exclusive rename (RENAME_EXCL), which fails instead of replacing. This is the approach
/// the command-line tool uses.
public enum NewFile {
    /// Writes `data` under the first free name `name(1)`, `name(2)`, ... and returns where it went. A name taken
    /// at the moment of the rename moves on to the next number.
    @discardableResult
    public static func write(_ data: Data, in folder: URL, name: (Int) -> String, maxAttempts: Int = 10_000) throws -> URL {
        try write(data, in: folder, name: name, maxAttempts: maxAttempts, beforeRename: nil)
    }

    /// `beforeRename` lets tests create a file at the chosen name in the gap where another writer could.
    static func write(_ data: Data, in folder: URL, name: (Int) -> String, maxAttempts: Int = 10_000, beforeRename: ((URL) -> Void)?) throws -> URL {
        let temp = folder.appendingPathComponent(".semna-\(UUID().uuidString).tmp")
        let fd = open(temp.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o666)
        guard fd >= 0 else { throw CocoaError(.fileWriteNoPermission, userInfo: [NSFilePathErrorKey: folder.path, NSUnderlyingErrorKey: POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)]) }
        var written = 0
        let ok = data.withUnsafeBytes { raw -> Bool in
            while written < data.count {
                let n = Darwin.write(fd, raw.baseAddress! + written, data.count - written)
                if n < 0, errno == EINTR { continue }
                if n <= 0 { return false }
                written += n
            }
            return fsync(fd) == 0
        }
        close(fd)
        guard ok else {
            unlink(temp.path)
            throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: folder.path])
        }
        for n in 1...max(1, maxAttempts) {
            let target = folder.appendingPathComponent(name(n))
            var st = stat()
            if lstat(target.path, &st) == 0 { continue }
            beforeRename?(target)
            if renamex_np(temp.path, target.path, UInt32(RENAME_EXCL)) == 0 { return target }
            if errno == EEXIST { continue }
            let code = errno
            unlink(temp.path)
            throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: target.path, NSUnderlyingErrorKey: POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)])
        }
        unlink(temp.path)
        throw CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey: folder.path])
    }
}
