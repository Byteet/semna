import Darwin
import Foundation

/// A token driver Semna knows how to find. Semna ships no vendor drivers: users install them from the
/// manufacturer or STISC, and Semna looks where those installers put them. See docs/drivers.json.
public struct DriverSpec: Hashable, Sendable {
    public let id: String
    public let vendor: String
    /// File names looked up in the driver folder chosen in Settings and in the app bundle, in order.
    public let files: [String]
    /// Absolute paths where the official installers put the library, in order. These are only used when
    /// neither the file nor any folder above it can be changed by this user account.
    public let installPaths: [String]

    public init(id: String, vendor: String, files: [String], installPaths: [String]) {
        self.id = id; self.vendor = vendor; self.files = files; self.installPaths = installPaths
    }
}

/// Where a driver was found.
public enum DriverSource: String, Hashable, Sendable {
    /// The folder the user chose in Settings.
    case folder
    /// Inside Semna.app. Only local development builds carry drivers, public releases never do.
    case bundled
    /// Where the official installer puts it.
    case installed
    /// A single file the user added in Settings.
    case added
}

/// One driver to load, or a known driver that was not found.
public struct LocatedDriver: Hashable, Sendable {
    public let file: String
    public let vendor: String?
    /// The resolved path that is loaded. Empty when nothing was found.
    public let path: String
    public let source: DriverSource?
    /// Copies that exist but were not loaded because this user account, or everyone, can change them.
    public let refused: [String]
}

public enum DriverLocator {
    /// The drivers used with Moldovan tokens. Install paths come from vendor documentation and installers,
    /// listed with their sources in docs/drivers.json. Keep both in step.
    public static let known: [DriverSpec] = [
        // SafeNet eToken, and Thales IDPrime cards: SafeNet Authentication Client's libeToken loads the IDPrime
        // token engines from its own framework. /usr/local/lib/libeTPkcs11.dylib links to it.
        DriverSpec(
            id: "safenet", vendor: "SafeNet / Thales IDPrime",
            files: ["libeToken.dylib", "libeTPkcs11.dylib"],
            installPaths: [
                "/usr/local/lib/libeTPkcs11.dylib",
                "/usr/local/lib/pkcs11/libeTPkcs11.dylib",
                "/Library/Frameworks/eToken.framework/Versions/Current/libeToken.dylib",
                "/Library/Frameworks/eToken.framework/Versions/A/libeToken.dylib",
                moldSign + "libeToken.dylib",
            ]),
        DriverSpec(
            id: "bit4id", vendor: "bit4id",
            files: ["libbit4xpki.dylib"],
            installPaths: [
                "/Library/bit4id/pkcs11/libbit4xpki.dylib",
                "/Applications/PKIManager-bit4id.app/Contents/Resources/etc/libbit4xpki.dylib",
                moldSign + "libbit4xpki.dylib",
            ]),
        DriverSpec(
            id: "feitian", vendor: "Feitian ePass2003",
            files: ["libcastle.1.0.0.dylib", "libcastle_v2.1.0.0.dylib", "libcastle.dylib"],
            installPaths: [
                "/usr/local/lib/libcastle.1.0.0.dylib",
                "/usr/local/lib/libcastle_v2.1.0.0.dylib",
                "/usr/local/lib/libcastle.dylib",
                moldSign + "libcastle.1.0.0.dylib",
            ]),
        DriverSpec(
            id: "acos5", vendor: "ACS CryptoMate (ACOS5)",
            files: ["libacos5pkcs11.dylib"],
            installPaths: ["/usr/local/lib/libacos5pkcs11.dylib", moldSign + "libacos5pkcs11.dylib"]),
    ]

    /// MoldSign's own driver folder, searched last. Admin accounts can change /Applications, so for them
    /// these copies are refused and Settings explains how to choose the folder instead.
    static let moldSign = "/Applications/STISC/MoldSign/native_lib/"

    /// Drivers inside Semna.app, in Contents/Frameworks. Debug builds run outside a bundle (swift test,
    /// swift run) fall back to the optional local folder Vendor/drivers, which is never committed.
    public static let bundledFolder: String? = {
        if let bundled = Bundle.main.privateFrameworksPath, containsDriver(bundled) { return bundled }
        #if DEBUG
        let dev = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Vendor/drivers").path
        if containsDriver(dev) { return dev }
        #endif
        return nil
    }()

    private static func containsDriver(_ folder: String) -> Bool {
        known.contains { spec in spec.files.contains { FileManager.default.fileExists(atPath: (folder as NSString).appendingPathComponent($0)) } }
    }

    /// Finds each known driver. The folder chosen in Settings is searched first, because choosing one means
    /// the user wants those drivers, then the app bundle, then the official install paths. The first copy
    /// found wins, and a file reached twice through links or folders is loaded once. Files the user added
    /// one by one come last.
    public static func locate(folder: String?, bundled: String? = DriverLocator.bundledFolder, extra: [String] = [],
                              specs: [DriverSpec] = DriverLocator.known,
                              isProtected: (String) -> Bool = DriverLocator.isProtected) -> [LocatedDriver] {
        var seen = Set<String>()
        var out: [LocatedDriver] = []
        for spec in specs {
            var candidates: [(String, DriverSource)] = []
            if let folder, !folder.isEmpty { candidates += spec.files.map { ((folder as NSString).appendingPathComponent($0), .folder) } }
            if let bundled { candidates += spec.files.map { ((bundled as NSString).appendingPathComponent($0), .bundled) } }
            candidates += spec.installPaths.map { ($0, .installed) }
            var hit: LocatedDriver?
            var refused: [String] = []
            for (path, source) in candidates {
                guard let real = resolved(path) else { continue }
                // Already loaded for another entry, for example through a link.
                if seen.contains(real) { continue }
                // The user's own choices are trusted as chosen. Automatic finds must be out of the user's reach,
                // so another program running as this user cannot plant a driver that would see the PIN.
                if source == .installed, !isProtected(real) {
                    if !refused.contains(path) { refused.append(path) }
                    continue
                }
                seen.insert(real)
                hit = LocatedDriver(file: (real as NSString).lastPathComponent, vendor: spec.vendor, path: real, source: source, refused: [])
                break
            }
            out.append(hit ?? LocatedDriver(file: spec.files[0], vendor: spec.vendor, path: "", source: nil, refused: refused))
        }
        for path in extra {
            guard let real = resolved(path) else {
                out.append(LocatedDriver(file: (path as NSString).lastPathComponent, vendor: nil, path: path, source: .added, refused: []))
                continue
            }
            guard seen.insert(real).inserted else { continue }
            out.append(LocatedDriver(file: (real as NSString).lastPathComponent, vendor: nil, path: real, source: .added, refused: []))
        }
        return out
    }

    /// The canonical path of an existing regular file, with every link resolved. nil when it does not exist.
    public static func resolved(_ path: String) -> String? {
        guard let c = realpath(path, nil) else { return nil }
        defer { free(c) }
        let real = String(cString: c)
        var st = stat()
        guard stat(real, &st) == 0, (st.st_mode & S_IFMT) == S_IFREG else { return nil }
        return real
    }

    /// True when neither the file nor any folder above it can be changed by this user account or by
    /// everyone. Anything the user can change, another program running as the user can change too.
    /// Folders writable by the admin group, such as /Applications, fail this for admin accounts.
    public static func isProtected(_ path: String) -> Bool {
        let me = getuid()
        if me == 0 { return false }
        var p = path
        while true {
            var st = stat()
            guard lstat(p, &st) == 0 else { return false }
            if (st.st_mode & S_IFMT) == S_IFLNK { return false }
            if st.st_mode & S_IWOTH != 0 { return false }
            if st.st_uid == me { return false }
            if access(p, W_OK) == 0 { return false }
            if p == "/" { return true }
            p = (p as NSString).deletingLastPathComponent
            if p.isEmpty { return false }
        }
    }
}
