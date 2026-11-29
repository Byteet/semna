import Darwin
import Foundation
import SemnaCore

public enum Files {
    /// Largest input the tool reads. Signing loads the whole file, as the app does.
    public static let defaultLimit = 512 << 20

    /// Reads a regular file. Directories, devices and FIFOs are refused.
    public static func readRegular(_ path: String, limit: Int = defaultLimit) throws -> Data {
        // O_NONBLOCK: opening a FIFO for reading otherwise waits for a writer forever, before the regular-file
        // check below could refuse it. It changes nothing for regular files.
        let fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC)
        guard fd >= 0 else { throw CLIError.usage("Cannot open \(path): \(String(cString: strerror(errno)))") }
        defer { close(fd) }
        return try readOpen(fd, name: path, limit: limit)
    }

    static func readOpen(_ fd: Int32, name: String, limit: Int) throws -> Data {
        var st = stat()
        guard fstat(fd, &st) == 0 else { throw CLIError.usage("Cannot read \(name).") }
        guard (st.st_mode & S_IFMT) == S_IFREG else { throw CLIError.usage("Not a regular file: \(name)") }
        guard st.st_size <= off_t(limit) else { throw CLIError.usage("\(name) is larger than the \(limit >> 20) MiB limit.") }
        let size = Int(st.st_size)
        var data = Data(count: size)
        var done = 0
        let ok = data.withUnsafeMutableBytes { raw -> Bool in
            while done < size {
                let n = Darwin.read(fd, raw.baseAddress! + done, size - done)
                if n < 0, errno == EINTR { continue }
                if n <= 0 { return false }
                done += n
            }
            return true
        }
        guard ok else { throw CLIError.usage("Cannot read \(name).") }
        return data
    }

    public static func exists(_ path: String) -> Bool {
        var st = stat()
        return lstat(path, &st) == 0
    }

    /// Writes a new file and never replaces an existing one, even if it appears while signing runs.
    /// The data goes to a temporary file in the same folder first, so a failure leaves nothing half written.
    public static func writeNew(_ data: Data, to url: URL, mode: mode_t = 0o644) throws {
        let dir = url.deletingLastPathComponent()
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: dir.path, isDirectory: &isDir), isDir.boolValue else {
            throw CLIError.usage("The folder \(dir.path) does not exist.")
        }
        if exists(url.path) { throw CLIError.usage("\(url.path) already exists. Semna never overwrites files.", kind: "exists") }
        let temp = dir.appendingPathComponent(".\(url.lastPathComponent).\(UUID().uuidString).tmp")
        let fd = open(temp.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, mode)
        guard fd >= 0 else { throw CLIError.usage("Cannot write in \(dir.path): \(String(cString: strerror(errno)))") }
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
        guard ok else { unlink(temp.path); throw CLIError.usage("Could not write \(url.path).") }
        guard renamex_np(temp.path, url.path, UInt32(RENAME_EXCL)) == 0 else {
            let why = errno == EEXIST ? "already exists. Semna never overwrites files." : String(cString: strerror(errno))
            unlink(temp.path)
            throw CLIError.usage("\(url.path) \(why)", kind: errno == EEXIST ? "exists" : "error")
        }
    }

    /// `name.ext`, then `name-2.ext`, `name-3.ext`... in the folder: the first that does not exist.
    public static func nextFree(_ fileName: String, in folder: URL) -> URL {
        let ext = (fileName as NSString).pathExtension
        let base = (fileName as NSString).deletingPathExtension
        var candidate = folder.appendingPathComponent(fileName)
        var n = 2
        while exists(candidate.path) {
            candidate = folder.appendingPathComponent(ext.isEmpty ? "\(base)-\(n)" : "\(base)-\(n).\(ext)")
            n += 1
        }
        return candidate
    }

    public static func isPDF(_ data: Data) -> Bool { data.prefix(1024).range(of: Data("%PDF-".utf8)) != nil }
}
