import CPKCS11
import Foundation

public struct DriverStatus: Identifiable, Hashable, Sendable {
    public enum State: Hashable, Sendable {
        /// `noNativeSlice`: the driver has no slice for the architecture Semna runs as (see `processArchitecture`).
        case ready, missing, noNativeSlice(archs: String), failed(String)
    }
    public let file: String
    /// The resolved path loaded, or empty when the driver was not found.
    public let path: String
    public var state: State
    public var cryptoki: String?
    public var slotCount: Int
    public var lastIssue: String?
    /// The maker, for drivers Semna knows. nil for files the user added.
    public var vendor: String? = nil
    public var source: DriverSource? = nil
    /// Copies found but not loaded, because this user account can change them.
    public var refused: [String] = []
    public var id: String { path.isEmpty ? file : path }
}

public struct TokenCertificate: Identifiable, Hashable, Sendable {
    public let certificate: Certificate
    public let objectID: Data?
    public let label: String?
    public var id: Data { certificate.der }
}

public struct TokenSnapshot: Identifiable, Hashable, Sendable {
    public let driver: String
    public let slot: UInt
    public let reader: String
    public let label: String
    public let manufacturer: String
    public let model: String
    public let serial: String
    public let pinLocked: Bool
    public let pinCountLow: Bool
    public let pinFinalTry: Bool
    public let pukLocked: Bool
    public let pukCountLow: Bool
    public let pukFinalTry: Bool
    public let hardwareVersion: String
    public let firmwareVersion: String
    /// In bytes. nil when the token does not say.
    public let totalMemory: Int?
    public let freeMemory: Int?
    public let minPin: Int
    public let maxPin: Int
    public let supportsPSS: Bool
    public let certificates: [TokenCertificate]
    public var id: String { "\(driver)#\(slot)#\(serial)" }
}

public struct TokenRef: Hashable, Sendable {
    public let driver: String
    public let slot: UInt
    public let objectID: Data?
    public let certificateDER: Data
    public init(driver: String, slot: UInt, objectID: Data?, certificateDER: Data) {
        self.driver = driver; self.slot = slot; self.objectID = objectID; self.certificateDER = certificateDER
    }
}

/// Signs and decrypts with a token key. Used by the PDF, XAdES and CMS code, and faked in tests if needed.
public protocol TokenSigner {
    var certificate: Certificate { get }
    func sign(_ message: Data, algorithm: SignatureAlgorithm) throws -> Data
    func decrypt(_ ciphertext: Data) throws -> Data
}

extension TokenSigner {
    public func signSHA(_ message: Data, hash: HashAlgorithm) throws -> Data {
        try sign(message, algorithm: SignatureAlgorithm(hash: hash, padding: .pkcs1))
    }
}

/// Owns the drivers. All driver calls run on one serial queue, as many tokens are not thread safe.
public final class TokenManager: @unchecked Sendable {
    private let queue = DispatchQueue(label: "semna.tokens")
    private var modules: [String: P11Module] = [:]
    private var certCache: [String: [TokenCertificate]] = [:]
    private var issues: [String: String] = [:]
    public private(set) var located: [LocatedDriver]
    /// Paths loaded, in search order.
    public var driverPaths: [String] { located.filter { !$0.path.isEmpty }.map(\.path) }

    /// Exactly these drivers, with no search. Used by tests and the development mock token.
    public init(drivers: [String]) {
        located = drivers.map { LocatedDriver(file: ($0 as NSString).lastPathComponent, vendor: nil, path: $0, source: .added, refused: []) }
    }

    /// Searches for the known drivers: the folder chosen in Settings, the app bundle, then the official
    /// install paths. `extra` holds files the user added one by one.
    public init(folder: String?, extra: [String] = []) {
        located = DriverLocator.locate(folder: folder, extra: extra)
    }

    /// The same search with the bundled driver folder given explicitly. The command-line tool passes nil:
    /// it is not an app bundle, and a Frameworks folder beside its binary may be writable by the user.
    public init(folder: String?, extra: [String] = [], bundled: String?) {
        located = DriverLocator.locate(folder: folder, bundled: bundled, extra: extra)
    }

    public func configure(folder: String?, extra: [String] = []) {
        let found = DriverLocator.locate(folder: folder, extra: extra)
        queue.sync {
            modules.values.forEach { $0.finalize() }
            modules = [:]; certCache = [:]; issues = [:]
            located = found
        }
    }

    /// The architecture this process runs as, in the names `nativeArchitectures` uses.
    public static var processArchitecture: String {
        #if arch(arm64)
        "arm64"
        #else
        "x86_64"
        #endif
    }

    /// True when this x86_64 copy of Semna runs on Apple Silicon through Rosetta.
    public static var isTranslated: Bool {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        return sysctlbyname("sysctl.proc_translated", &value, &size, nil, 0) == 0 && value == 1
    }

    private func nativeArchitectures(_ path: String) -> [String] {
        guard let f = FileHandle(forReadingAtPath: path), let d = try? f.read(upToCount: 4096), d.count >= 8 else { return [] }
        try? f.close()
        let b = [UInt8](d)
        func be(_ o: Int) -> UInt32 { UInt32(b[o]) << 24 | UInt32(b[o+1]) << 16 | UInt32(b[o+2]) << 8 | UInt32(b[o+3]) }
        func name(_ c: UInt32) -> String {
            switch c { case 0x0100000C: "arm64"; case 0x01000007: "x86_64"; case 7: "i386"; default: "other" }
        }
        if be(0) == 0xCAFEBABE {
            // Only the slices described in the 4 KB read can be named. A junk count (up to 4 billion) in a file that
            // merely starts like a fat binary used to spin through every value while the token queue was blocked.
            let n = min(Int(be(4)), (b.count - 8) / 20)
            return (0..<n).compactMap { i in
                let o = 8 + i * 20
                return o + 4 <= b.count ? name(be(o)) : nil
            }
        }
        if be(0) == 0xCFFAEDFE {
            let c = UInt32(b[4]) | UInt32(b[5]) << 8 | UInt32(b[6]) << 16 | UInt32(b[7]) << 24
            return [name(c)]
        }
        return []
    }

    /// Names of the smart card readers macOS sees. Very cheap, so it is what the app polls: drivers are
    /// only touched when this changes, because re-initialising them costs real CPU.
    public static func readerFingerprint() -> String {
        var buffer = [CChar](repeating: 0, count: 8192)
        let written = Int(semna_list_readers(&buffer, UInt(buffer.count)))
        return String(decoding: buffer.prefix(written).map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }

    /// Scans all drivers once. `refreshDrivers` re-initialises drivers that list no slots, which several
    /// need before they notice a new token. Only pass true when something may have changed.
    public func scan(refreshDrivers: Bool = true) -> (tokens: [TokenSnapshot], drivers: [DriverStatus]) {
        queue.sync {
            var tokens: [TokenSnapshot] = []
            var statuses: [DriverStatus] = []
            var seenCerts = Set<Data>()
            for entry in located {
                let file = entry.file, path = entry.path
                func status(_ state: DriverStatus.State, cryptoki: String? = nil, slots: Int = 0, issue: String? = nil) -> DriverStatus {
                    DriverStatus(file: file, path: path, state: state, cryptoki: cryptoki, slotCount: slots, lastIssue: issue,
                                 vendor: entry.vendor, source: entry.source, refused: entry.refused)
                }
                guard !path.isEmpty, FileManager.default.fileExists(atPath: path) else {
                    statuses.append(status(.missing))
                    continue
                }
                let archs = nativeArchitectures(path)
                // A driver loads into Semna's own process, so it needs a slice for the architecture Semna runs as:
                // arm64 on Apple Silicon, x86_64 on an Intel Mac (or under Rosetta).
                if !archs.isEmpty, !archs.contains(Self.processArchitecture) {
                    statuses.append(status(.noNativeSlice(archs: archs.joined(separator: ", "))))
                    continue
                }
                do {
                    let module = try loadedModule(path)
                    var slots = try module.slots()
                    if slots.isEmpty, refreshDrivers {
                        module.finalize()
                        try module.initialize()
                        slots = try module.slots()
                    }
                    issues[file] = nil
                    // Forget certificates for any slot without a token. Some drivers drop the slot itself on
                    // removal, so this cannot rely on the slot still being listed.
                    let present = slots.filter { (try? module.slotInfo($0).present) == true }
                    let liveKeys = Set(present.map { "\(file)#\($0)" })
                    for key in certCache.keys where key.hasPrefix("\(file)#") && !liveKeys.contains(key) {
                        certCache[key] = nil
                    }
                    for slot in present {
                        guard let info = try? module.slotInfo(slot) else { continue }
                        do {
                            let t = try readToken(module, file: file, slot: slot, reader: info.description)
                            // Some tokens answer on more than one driver. Show each once.
                            let fresh = t.certificates.contains { !seenCerts.contains($0.certificate.der) } || t.certificates.isEmpty
                            if fresh {
                                t.certificates.forEach { seenCerts.insert($0.certificate.der) }
                                tokens.append(t)
                            }
                        } catch {
                            // A driver rejecting a token it does not own is normal, so this is only reported in diagnostics.
                            issues[file] = (error as? SemnaError)?.errorDescription ?? "\(error)"
                        }
                    }
                    statuses.append(status(.ready, cryptoki: module.cryptokiVersion, slots: slots.count, issue: issues[file]))
                } catch {
                    statuses.append(status(.failed((error as? SemnaError)?.errorDescription ?? "\(error)")))
                }
            }
            // A token seen by a driver with no certificates is noise if another driver read it properly.
            if tokens.contains(where: { !$0.certificates.isEmpty }) {
                tokens.removeAll { $0.certificates.isEmpty }
            }
            return (tokens, statuses)
        }
    }

    private func loadedModule(_ path: String) throws -> P11Module {
        if let m = modules[path] { return m }
        let m = try P11Module(path: path)
        try m.initialize()
        modules[path] = m
        return m
    }

    private func readToken(_ module: P11Module, file: String, slot: UInt, reader: String) throws -> TokenSnapshot {
        let info = try module.tokenInfo(slot)
        let t = P11Module.tokenText(info)
        let cacheKey = "\(file)#\(slot)"
        var certs = certCache[cacheKey]
        if certs == nil {
            let session = try module.open(slot)
            defer { session.close() }
            certs = try readCertificates(session)
            certCache[cacheKey] = certs
        }
        return TokenSnapshot(
            driver: file, slot: slot, reader: reader, label: t.label, manufacturer: t.manufacturer, model: t.model, serial: t.serial,
            pinLocked: info.flags & PKCS11.flagUserPinLocked != 0,
            pinCountLow: info.flags & PKCS11.flagUserPinCountLow != 0,
            pinFinalTry: info.flags & PKCS11.flagUserPinFinalTry != 0,
            pukLocked: info.flags & PKCS11.flagSOPinLocked != 0,
            pukCountLow: info.flags & PKCS11.flagSOPinCountLow != 0,
            pukFinalTry: info.flags & PKCS11.flagSOPinFinalTry != 0,
            hardwareVersion: "\(info.hardwareVersion.major).\(info.hardwareVersion.minor)",
            firmwareVersion: "\(info.firmwareVersion.major).\(info.firmwareVersion.minor)",
            totalMemory: Self.memory(info.ulTotalPublicMemory, info.ulTotalPrivateMemory),
            freeMemory: Self.memory(info.ulFreePublicMemory, info.ulFreePrivateMemory),
            // Drivers may report these as "unavailable", a huge value, and 0 can mean no limit. Both become unknown (0).
            minPin: info.ulMinPinLen <= 256 ? Int(info.ulMinPinLen) : 0, maxPin: info.ulMaxPinLen <= 256 ? Int(info.ulMaxPinLen) : 0,
            supportsPSS: module.mechanisms(slot).contains(PKCS11.ckmRSAPSS),
            certificates: certs ?? [])
    }

    /// Tokens report "unavailable" or "no limit" as very large values, and those mean nothing to show.
    private static func memory(_ a: UInt, _ b: UInt) -> Int? {
        let limit: UInt = 1 << 40
        guard a < limit, b < limit, a + b > 0 else { return nil }
        return Int(a + b)
    }

    private func readCertificates(_ session: P11Session) throws -> [TokenCertificate] {
        var out: [TokenCertificate] = []
        for object in try session.find(cls: PKCS11.ckoCertificate) {
            guard let der = session.attribute(object, PKCS11.ckaValue), let cert = try? Certificate(der: der) else { continue }
            let label = session.attribute(object, PKCS11.ckaLabel).flatMap { String(data: $0, encoding: .utf8) }
            out.append(TokenCertificate(certificate: cert, objectID: session.attribute(object, PKCS11.ckaID), label: label))
        }
        // Leaf certificates first. CA certificates stored on the token cannot sign.
        return out.filter { !$0.certificate.keyUsage.contains(.keyCertSign) } + out.filter { $0.certificate.keyUsage.contains(.keyCertSign) }
    }

    private func module(for ref: (driver: String, slot: UInt)) throws -> P11Module {
        guard let path = driverPaths.first(where: { ($0 as NSString).lastPathComponent == ref.driver }) else {
            throw SemnaError.tokenRemoved
        }
        return try loadedModule(path)
    }

    private func mapLoginError(_ error: Error, module: P11Module, slot: UInt) -> Error {
        guard case let SemnaError.pkcs11(_, rv) = error else { return error }
        switch rv {
        case 0xA0:
            var hint = AttemptsHint.unknown
            if let i = try? module.tokenInfo(slot) {
                if i.flags & PKCS11.flagUserPinFinalTry != 0 { hint = .finalTry }
                else if i.flags & PKCS11.flagUserPinCountLow != 0 { hint = .low }
            }
            return SemnaError.wrongPIN(attemptsLeft: hint)
        case 0xA4: return SemnaError.pinLocked
        case 0xA1: return SemnaError.pinRejected
        case 0xA2: return SemnaError.pinLength
        case 0xE0, 0x32, 0xB3, 0xE1: return SemnaError.tokenRemoved
        default: return error
        }
    }

    /// Runs `body` with a logged in session and private key handle, always logging out afterwards.
    private func withKey<T>(_ ref: TokenRef, pin: Data, progress: SigningProgress? = nil, _ body: (P11Session, CK_OBJECT_HANDLE) throws -> T) throws -> T {
        try queue.sync {
            progress?(.connecting)
            let m = try module(for: (ref.driver, ref.slot))
            let session: P11Session
            do { session = try m.open(ref.slot) } catch { throw mapLoginError(error, module: m, slot: ref.slot) }
            defer { session.close() }
            do {
                progress?(.checkingPIN)
                try session.login(pin: pin)
                var keys = try session.find(cls: PKCS11.ckoPrivateKey, id: ref.objectID)
                if keys.isEmpty, ref.objectID != nil { keys = try session.find(cls: PKCS11.ckoPrivateKey) }
                guard let key = keys.first else { throw SemnaError.keyNotFound }
                return try body(session, key)
            } catch {
                throw mapLoginError(error, module: m, slot: ref.slot)
            }
        }
    }

    public func signer(for ref: TokenRef, pin: Data) throws -> TokenSigner {
        let cert = try Certificate(der: ref.certificateDER)
        guard cert.isRSA else { throw SemnaError.unsupportedKey }
        return PKCS11Signer(manager: self, ref: ref, certificate: cert, pin: pin)
    }

    /// Checks the PIN before any document work starts. A wrong PIN fails here with nothing written.
    public func verifyPIN(_ ref: TokenRef, pin: Data, progress: SigningProgress? = nil) throws {
        try withKey(ref, pin: pin, progress: progress) { _, _ in }
    }

    public func changePIN(driver: String, slot: UInt, old: Data, new: Data) throws {
        try queue.sync {
            let m = try module(for: (driver, slot))
            let session = try m.open(slot, readWrite: true)
            defer { session.close() }
            do {
                do {
                    try session.setPIN(old: old, new: new)
                } catch let SemnaError.pkcs11(_, rv) where rv == 0x101 {
                    // The standard allows this without a login, but some tokens insist on one.
                    try session.login(pin: old)
                    try session.setPIN(old: old, new: new)
                }
            } catch { throw mapLoginError(error, module: m, slot: slot) }
        }
    }

    public func resetPIN(driver: String, slot: UInt, puk: Data, new: Data) throws {
        try queue.sync {
            let m = try module(for: (driver, slot))
            let session = try m.open(slot, readWrite: true)
            defer { session.close() }
            do {
                do {
                    try session.login(pin: puk, as: PKCS11.ckuSO)
                } catch let SemnaError.pkcs11(_, rv) where rv == 0xA4 {
                    throw SemnaError.pukLocked
                }
                try session.initPIN(new: new)
            } catch { throw mapLoginError(error, module: m, slot: slot) }
        }
    }

    /// Changes the PUK itself. A wrong entry uses up a PUK attempt, and the sheet says so first.
    public func changePUK(driver: String, slot: UInt, old: Data, new: Data) throws {
        try queue.sync {
            let m = try module(for: (driver, slot))
            let session = try m.open(slot, readWrite: true)
            defer { session.close() }
            do {
                do {
                    try session.login(pin: old, as: PKCS11.ckuSO)
                } catch let SemnaError.pkcs11(_, rv) where rv == 0xA4 {
                    throw SemnaError.pukLocked
                }
                try session.setPIN(old: old, new: new)
            } catch { throw mapLoginError(error, module: m, slot: slot) }
        }
    }

    public func shutdown() {
        queue.sync {
            modules.values.forEach { $0.finalize() }
            modules = [:]
        }
    }

    final class PKCS11Signer: TokenSigner {
        let manager: TokenManager
        let ref: TokenRef
        let certificate: Certificate
        private var pin: Data
        init(manager: TokenManager, ref: TokenRef, certificate: Certificate, pin: Data) {
            self.manager = manager; self.ref = ref; self.certificate = certificate; self.pin = pin
        }
        deinit { pin.wipe() }

        func sign(_ message: Data, algorithm: SignatureAlgorithm) throws -> Data {
            try manager.withKey(ref, pin: pin) { session, key in
                try session.sign(key: key, message: message, algorithm: algorithm, pin: pin)
            }
        }

        func decrypt(_ ciphertext: Data) throws -> Data {
            try manager.withKey(ref, pin: pin) { session, key in
                try session.decryptRSA(key: key, ciphertext: ciphertext, pin: pin)
            }
        }
    }
}
