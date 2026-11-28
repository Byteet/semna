import Foundation
import Security

public enum ShredAlgorithm: String, CaseIterable, Identifiable, Sendable {
    case random, dod3, dod7, gutmann
    public var id: String { rawValue }

    /// One entry per pass. nil is a random pass.
    public func passes(randomCount: Int = 3) -> [[UInt8]?] {
        switch self {
        case .random:
            return Array(repeating: nil, count: max(1, randomCount))
        case .dod3:
            return [[0x00], [0xFF], nil]
        case .dod7:
            return [[0xF6], [0x00], [0xFF], nil, [0x00], [0xFF], nil]
        case .gutmann:
            let fixed: [[UInt8]] = [
                [0x55], [0xAA], [0x92, 0x49, 0x24], [0x49, 0x24, 0x92], [0x24, 0x92, 0x49],
                [0x00], [0x11], [0x22], [0x33], [0x44], [0x55], [0x66], [0x77], [0x88], [0x99],
                [0xAA], [0xBB], [0xCC], [0xDD], [0xEE], [0xFF],
                [0x92, 0x49, 0x24], [0x49, 0x24, 0x92], [0x24, 0x92, 0x49],
                [0x6D, 0xB6, 0xDB], [0xB6, 0xDB, 0x6D], [0xDB, 0x6D, 0xB6],
            ]
            let randoms: [[UInt8]?] = Array(repeating: nil, count: 4)
            return randoms + fixed.map { Optional($0) } + randoms
        }
    }
}

/// Overwrites a file in place, then removes it. On SSDs and APFS this is best effort: wear levelling and
/// copy on write can keep old blocks, so the UI says so. FileVault is the real protection there.
public enum Shredder {
    public static func shred(_ url: URL, algorithm: ShredAlgorithm, randomCount: Int = 3, progress: ((Double) -> Void)? = nil) throws {
        let path = url.path
        var info = stat()
        guard lstat(path, &info) == 0 else { throw SemnaError.io("The file could not be read.") }
        guard (info.st_mode & S_IFMT) == S_IFREG else { throw SemnaError.refused("Only regular files can be securely deleted.") }
        guard info.st_nlink == 1 else { throw SemnaError.refused("This file has other hard links, so overwriting would damage them.") }
        let size = Int(info.st_size)
        let fd = open(path, O_WRONLY | O_NOFOLLOW)
        guard fd >= 0 else { throw SemnaError.io("The file could not be opened for writing.") }
        defer { close(fd) }
        let chunk = 1 << 20
        var buffer = [UInt8](repeating: 0, count: chunk)
        let passes = algorithm.passes(randomCount: randomCount)
        for (index, pattern) in passes.enumerated() {
            guard lseek(fd, 0, SEEK_SET) == 0 else { throw SemnaError.io("Seek failed.") }
            var written = 0
            while written < size {
                let n = min(chunk, size - written)
                if let pattern {
                    for i in 0..<n { buffer[i] = pattern[(written + i) % pattern.count] }
                } else {
                    guard SecRandomCopyBytes(kSecRandomDefault, n, &buffer) == errSecSuccess else {
                        throw SemnaError.io("The system random generator failed.")
                    }
                }
                let wrote = buffer.withUnsafeBytes { write(fd, $0.baseAddress, n) }
                guard wrote == n else { throw SemnaError.io("Writing failed. The file was not removed.") }
                written += n
            }
            _ = fcntl(fd, F_FULLFSYNC)
            progress?(Double(index + 1) / Double(passes.count))
        }
        guard ftruncate(fd, 0) == 0 else { throw SemnaError.io("Truncating failed. The file was not removed.") }
        _ = fcntl(fd, F_FULLFSYNC)
        let renamed = url.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        let target = rename(path, renamed.path) == 0 ? renamed.path : path
        guard unlink(target) == 0 else { throw SemnaError.io("The file was overwritten but could not be removed.") }
    }
}
