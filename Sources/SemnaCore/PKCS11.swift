import CPKCS11
import Foundation

public enum PKCS11 {
    public static let cryptokiVersionsAccepted: ClosedRange<UInt8> = 2...3
    static let names: [UInt: String] = [
        0x00: "CKR_OK", 0x05: "CKR_GENERAL_ERROR", 0x06: "CKR_FUNCTION_FAILED", 0x07: "CKR_ARGUMENTS_BAD",
        0x12: "CKR_ATTRIBUTE_TYPE_INVALID", 0x30: "CKR_DEVICE_ERROR", 0x31: "CKR_DEVICE_MEMORY", 0x32: "CKR_DEVICE_REMOVED",
        0x40: "CKR_ENCRYPTED_DATA_INVALID", 0x50: "CKR_FUNCTION_CANCELED", 0x54: "CKR_FUNCTION_NOT_SUPPORTED",
        0x60: "CKR_KEY_HANDLE_INVALID", 0x70: "CKR_MECHANISM_INVALID", 0x71: "CKR_MECHANISM_PARAM_INVALID", 0x82: "CKR_OBJECT_HANDLE_INVALID",
        0xA0: "CKR_PIN_INCORRECT", 0xA1: "CKR_PIN_INVALID", 0xA2: "CKR_PIN_LEN_RANGE", 0xA3: "CKR_PIN_EXPIRED",
        0xA4: "CKR_PIN_LOCKED", 0xB3: "CKR_SESSION_HANDLE_INVALID", 0xE0: "CKR_TOKEN_NOT_PRESENT",
        0xE1: "CKR_TOKEN_NOT_RECOGNIZED", 0x100: "CKR_USER_ALREADY_LOGGED_IN", 0x101: "CKR_USER_NOT_LOGGED_IN",
        0x114: "CKR_USER_TYPE_INVALID", 0x190: "CKR_CRYPTOKI_NOT_INITIALIZED", 0x191: "CKR_CRYPTOKI_ALREADY_INITIALIZED",
    ]
    public static func name(of rv: UInt) -> String { names[rv] ?? String(format: "0x%lX", rv) }

    static let ckaClass: UInt = 0x00, ckaLabel: UInt = 0x03, ckaValue: UInt = 0x11, ckaID: UInt = 0x102
    static let ckaAlwaysAuthenticate: UInt = 0x202
    static let ckoCertificate: UInt = 1, ckoPrivateKey: UInt = 3
    static let ckuSO: UInt = 0, ckuUser: UInt = 1, ckuContextSpecific: UInt = 2
    static let ckmRSAPKCS: UInt = 1
    static let ckmRSAPSS: UInt = 0x0D
    static let serialSession: UInt = 4, rwSession: UInt = 2
    static let flagTokenPresent: UInt = 1
    static let flagUserPinCountLow: UInt = 0x0001_0000, flagUserPinFinalTry: UInt = 0x0002_0000
    static let flagUserPinLocked: UInt = 0x0004_0000, flagSOPinCountLow: UInt = 0x0010_0000
    static let flagSOPinFinalTry: UInt = 0x0020_0000, flagSOPinLocked: UInt = 0x0040_0000
    static let rvAlreadyInit: UInt = 0x191, rvUserAlreadyLoggedIn: UInt = 0x100
    static let rvGeneralError: UInt = 0x05, rvBufferTooSmall: UInt = 0x150
    /// Largest count or length believed from a driver. Int(_:) traps on a CK_ULONG above Int.max, and a buggy
    /// driver's huge answer would otherwise become a huge allocation.
    static let maxCount: CK_ULONG = 1 << 24
}

/// Fixed-width, space padded PKCS#11 text.
private func text<T>(_ field: T) -> String {
    withUnsafeBytes(of: field) { raw in
        let s = String(decoding: raw, as: UTF8.self)
        return s.trimmingCharacters(in: CharacterSet(charactersIn: " \0"))
    }
}

/// A loaded driver. Every call must happen on `TokenManager`'s serial queue.
final class P11Module {
    let path: String
    private let handle: UnsafeMutableRawPointer
    let fn: UnsafeMutablePointer<CK_FUNCTION_LIST>
    private(set) var initialized = false

    init(path: String) throws {
        self.path = path
        guard let h = dlopen(path, RTLD_NOW | RTLD_LOCAL) else {
            throw SemnaError.driverLoad(String(cString: dlerror()))
        }
        handle = h
        guard let sym = dlsym(h, "C_GetFunctionList") else {
            dlclose(h)
            throw SemnaError.driverLoad("not a PKCS#11 module")
        }
        let getList = unsafeBitCast(sym, to: CK_C_GetFunctionList.self)
        var list: UnsafeMutablePointer<CK_FUNCTION_LIST>?
        let rv = getList(&list)
        guard rv == 0, let list else {
            dlclose(h)
            throw SemnaError.pkcs11("C_GetFunctionList", rv)
        }
        fn = list
    }

    func initialize() throws {
        guard !initialized else { return }
        let rv = fn.pointee.C_Initialize(nil)
        guard rv == 0 || rv == PKCS11.rvAlreadyInit else { throw SemnaError.pkcs11("C_Initialize", rv) }
        initialized = true
    }

    func finalize() {
        guard initialized else { return }
        _ = fn.pointee.C_Finalize(nil)
        initialized = false
    }

    var cryptokiVersion: String {
        "\(fn.pointee.version.major).\(fn.pointee.version.minor)"
    }

    func slots() throws -> [UInt] {
        // A reader plugged in between the two calls makes the second answer CKR_BUFFER_TOO_SMALL with the new count.
        // That is asked again rather than reported as a failed driver.
        for _ in 0..<4 {
            var n: CK_ULONG = 0
            var rv = fn.pointee.C_GetSlotList(0, nil, &n)
            guard rv == 0 else { throw SemnaError.pkcs11("C_GetSlotList", rv) }
            guard n > 0 else { return [] }
            guard n <= PKCS11.maxCount else { throw SemnaError.pkcs11("C_GetSlotList", PKCS11.rvGeneralError) }
            var list = [CK_SLOT_ID](repeating: 0, count: Int(n))
            rv = fn.pointee.C_GetSlotList(0, &list, &n)
            if rv == PKCS11.rvBufferTooSmall { continue }
            guard rv == 0 else { throw SemnaError.pkcs11("C_GetSlotList", rv) }
            return Array(list.prefix(Int(min(n, CK_ULONG(list.count)))))
        }
        throw SemnaError.pkcs11("C_GetSlotList", PKCS11.rvBufferTooSmall)
    }

    func slotInfo(_ s: UInt) throws -> (description: String, present: Bool) {
        var info = CK_SLOT_INFO()
        let rv = fn.pointee.C_GetSlotInfo(s, &info)
        guard rv == 0 else { throw SemnaError.pkcs11("C_GetSlotInfo", rv) }
        return (text(info.slotDescription), info.flags & PKCS11.flagTokenPresent != 0)
    }

    func tokenInfo(_ s: UInt) throws -> CK_TOKEN_INFO {
        var info = CK_TOKEN_INFO()
        let rv = fn.pointee.C_GetTokenInfo(s, &info)
        guard rv == 0 else { throw SemnaError.pkcs11("C_GetTokenInfo", rv) }
        return info
    }

    func mechanisms(_ s: UInt) -> Set<UInt> {
        var n: CK_ULONG = 0
        guard fn.pointee.C_GetMechanismList(s, nil, &n) == 0, n > 0, n <= PKCS11.maxCount else { return [] }
        var list = [CK_MECHANISM_TYPE](repeating: 0, count: Int(n))
        guard fn.pointee.C_GetMechanismList(s, &list, &n) == 0 else { return [] }
        return Set(list.prefix(Int(min(n, CK_ULONG(list.count)))))
    }

    func open(_ s: UInt, readWrite: Bool = false) throws -> P11Session {
        var h: CK_SESSION_HANDLE = 0
        let flags = PKCS11.serialSession | (readWrite ? PKCS11.rwSession : 0)
        let rv = fn.pointee.C_OpenSession(s, flags, nil, nil, &h)
        guard rv == 0 else { throw SemnaError.pkcs11("C_OpenSession", rv) }
        return P11Session(module: self, handle: h)
    }

    static func tokenText(_ info: CK_TOKEN_INFO) -> (label: String, manufacturer: String, model: String, serial: String) {
        (text(info.label), text(info.manufacturerID), text(info.model), text(info.serialNumber))
    }
}

final class P11Session {
    let module: P11Module
    let handle: CK_SESSION_HANDLE
    private var loggedIn = false
    init(module: P11Module, handle: CK_SESSION_HANDLE) { self.module = module; self.handle = handle }
    private var fn: CK_FUNCTION_LIST { module.fn.pointee }

    func close() {
        if loggedIn { _ = fn.C_Logout(handle); loggedIn = false }
        _ = fn.C_CloseSession(handle)
    }

    func login(pin: Data, as user: UInt = PKCS11.ckuUser) throws {
        var bytes = [UInt8](pin)
        defer { memset_s(&bytes, bytes.count, 0, bytes.count) }
        let rv = fn.C_Login(handle, user, &bytes, CK_ULONG(bytes.count))
        if rv == PKCS11.rvUserAlreadyLoggedIn { return }
        guard rv == 0 else { throw SemnaError.pkcs11("C_Login", rv) }
        if user != PKCS11.ckuContextSpecific { loggedIn = true }
    }

    func find(cls: UInt, id: Data? = nil) throws -> [CK_OBJECT_HANDLE] {
        var classValue = cls
        var idBytes = id.map { [UInt8]($0) } ?? []
        return try withUnsafeMutablePointer(to: &classValue) { clsPtr -> [CK_OBJECT_HANDLE] in
            try idBytes.withUnsafeMutableBytes { idPtr -> [CK_OBJECT_HANDLE] in
                var attrs = [CK_ATTRIBUTE(type: PKCS11.ckaClass, pValue: clsPtr, ulValueLen: CK_ULONG(MemoryLayout<UInt>.size))]
                if id != nil {
                    attrs.append(CK_ATTRIBUTE(type: PKCS11.ckaID, pValue: idPtr.baseAddress, ulValueLen: CK_ULONG(idPtr.count)))
                }
                var rv = fn.C_FindObjectsInit(handle, &attrs, CK_ULONG(attrs.count))
                guard rv == 0 else { throw SemnaError.pkcs11("C_FindObjectsInit", rv) }
                defer { _ = fn.C_FindObjectsFinal(handle) }
                var out: [CK_OBJECT_HANDLE] = []
                var buf = [CK_OBJECT_HANDLE](repeating: 0, count: 16)
                while true {
                    var count: CK_ULONG = 0
                    rv = fn.C_FindObjects(handle, &buf, 16, &count)
                    guard rv == 0 else { throw SemnaError.pkcs11("C_FindObjects", rv) }
                    if count == 0 { break }
                    out.append(contentsOf: buf.prefix(Int(min(count, CK_ULONG(buf.count)))))
                    if out.count > 256 { break }
                }
                return out
            }
        }
    }

    func attribute(_ object: CK_OBJECT_HANDLE, _ type: UInt) -> Data? {
        var attr = CK_ATTRIBUTE(type: type, pValue: nil, ulValueLen: 0)
        guard fn.C_GetAttributeValue(handle, object, &attr, 1) == 0,
              attr.ulValueLen != CK_ULONG.max, attr.ulValueLen > 0, attr.ulValueLen <= PKCS11.maxCount else { return nil }
        var value = Data(count: Int(attr.ulValueLen))
        let rv = value.withUnsafeMutableBytes { raw -> CK_RV in
            attr.pValue = raw.baseAddress
            return fn.C_GetAttributeValue(handle, object, &attr, 1)
        }
        // The second answer may be shorter, never longer than the buffer it filled.
        return rv == 0 && attr.ulValueLen != CK_ULONG.max ? value.prefix(Int(min(attr.ulValueLen, CK_ULONG(value.count)))) : nil
    }

    /// Signs a message on the token. Handles keys with CKA_ALWAYS_AUTHENTICATE.
    func sign(key: CK_OBJECT_HANDLE, message: Data, algorithm: SignatureAlgorithm, pin: Data) throws -> Data {
        let digest = algorithm.hash.hash(message)
        switch algorithm.padding {
        case .pkcs1:
            var mech = CK_MECHANISM(mechanism: PKCS11.ckmRSAPKCS, pParameter: nil, ulParameterLen: 0)
            let digestInfo = DER.sequence(DER.sequence(DER.oid(algorithm.hash.oid), DER.null()), DER.octet(digest))
            return try sign(key: key, mechanism: &mech, input: digestInfo, pin: pin)
        case .pss:
            let ids = algorithm.hash.pkcs11PSS
            var params = CK_RSA_PKCS_PSS_PARAMS(hashAlg: ids.hash, mgf: ids.mgf, sLen: CK_ULONG(digest.count))
            return try withUnsafeMutablePointer(to: &params) { p in
                var mech = CK_MECHANISM(mechanism: PKCS11.ckmRSAPSS, pParameter: p, ulParameterLen: CK_ULONG(MemoryLayout<CK_RSA_PKCS_PSS_PARAMS>.size))
                return try sign(key: key, mechanism: &mech, input: digest, pin: pin)
            }
        }
    }

    private func sign(key: CK_OBJECT_HANDLE, mechanism: inout CK_MECHANISM, input: Data, pin: Data) throws -> Data {
        var rv = fn.C_SignInit(handle, &mechanism, key)
        guard rv == 0 else { throw SemnaError.pkcs11("C_SignInit", rv) }
        if let always = attribute(key, PKCS11.ckaAlwaysAuthenticate), always.first == 1 {
            try login(pin: pin, as: PKCS11.ckuContextSpecific)
        }
        var bytes = [UInt8](input)
        var size: CK_ULONG = 0
        rv = fn.C_Sign(handle, &bytes, CK_ULONG(bytes.count), nil, &size)
        guard rv == 0 else { throw SemnaError.pkcs11("C_Sign", rv) }
        guard size > 0, size <= PKCS11.maxCount else { throw SemnaError.pkcs11("C_Sign", PKCS11.rvGeneralError) }
        var output = [UInt8](repeating: 0, count: Int(size))
        rv = fn.C_Sign(handle, &bytes, CK_ULONG(bytes.count), &output, &size)
        guard rv == 0 else { throw SemnaError.pkcs11("C_Sign", rv) }
        return Data(output.prefix(Int(min(size, CK_ULONG(output.count)))))
    }

    func decryptRSA(key: CK_OBJECT_HANDLE, ciphertext: Data, pin: Data) throws -> Data {
        var mech = CK_MECHANISM(mechanism: PKCS11.ckmRSAPKCS, pParameter: nil, ulParameterLen: 0)
        var rv = fn.C_DecryptInit(handle, &mech, key)
        guard rv == 0 else { throw SemnaError.pkcs11("C_DecryptInit", rv) }
        if let always = attribute(key, PKCS11.ckaAlwaysAuthenticate), always.first == 1 {
            try login(pin: pin, as: PKCS11.ckuContextSpecific)
        }
        var input = [UInt8](ciphertext)
        var size = CK_ULONG(max(ciphertext.count, 512))
        var output = [UInt8](repeating: 0, count: Int(size))
        rv = fn.C_Decrypt(handle, &input, CK_ULONG(input.count), &output, &size)
        guard rv == 0 else { throw SemnaError.pkcs11("C_Decrypt", rv) }
        return Data(output.prefix(Int(min(size, CK_ULONG(output.count)))))
    }

    func setPIN(old: Data, new: Data) throws {
        var o = [UInt8](old), n = [UInt8](new)
        defer { memset_s(&o, o.count, 0, o.count); memset_s(&n, n.count, 0, n.count) }
        let rv = fn.C_SetPIN(handle, &o, CK_ULONG(o.count), &n, CK_ULONG(n.count))
        guard rv == 0 else { throw SemnaError.pkcs11("C_SetPIN", rv) }
    }

    func initPIN(new: Data) throws {
        var n = [UInt8](new)
        defer { memset_s(&n, n.count, 0, n.count) }
        let rv = fn.C_InitPIN(handle, &n, CK_ULONG(n.count))
        guard rv == 0 else { throw SemnaError.pkcs11("C_InitPIN", rv) }
    }
}
