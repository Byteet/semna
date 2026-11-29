import Foundation
import SemnaCore

/// What the operator allowed when starting `semna mcp`.
public struct MCPConfig {
    public var roots: RootSet
    public var context: Context
    public var unattended: UnattendedConfig?
    public var checkRevocation = false
    /// nil: unattended signatures carry no timestamp.
    public var timestampServer: String?
    /// Opens a file in the Semna app. Replaced in tests.
    public var openInApp: (String) throws -> Void = MCPConfig.openWithSemna
    /// Supplies the PIN for unattended signing. Replaced in tests; the real one reads the keychain.
    public var readPIN: (UnattendedConfig) throws -> Data = { try KeychainPIN.read(service: $0.keychainService, account: $0.keychainAccount) }
    /// A closed stderr must not raise either, so this uses the same failure-tolerant write as replies.
    public var log: (String) -> Void = { StandardStream.write("semna mcp: " + $0 + "\n", to: STDERR_FILENO) }

    public init(roots: RootSet, context: Context, unattended: UnattendedConfig? = nil) {
        self.roots = roots; self.context = context; self.unattended = unattended
    }

    /// `open -b app.semna.mac <file>`. The app shows unsigned files on its Sign screen.
    public static func openWithSemna(_ path: String) throws {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        p.arguments = ["-b", AppSettings.bundleIdentifier, "--", path]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        try p.run()
        p.waitUntilExit()
        guard p.terminationStatus == 0 else {
            throw ToolError("app_not_found", "The Semna app could not be opened. Install it from https://semna.md and try again.")
        }
    }
}

/// MCP over stdio: newline-delimited JSON-RPC 2.0. Serves both the current stateless protocol
/// (per-request `_meta`, `server/discover`) and the earlier `initialize` handshake.
public final class MCPServer {
    public static let modernVersion = "2026-07-28"
    public static let legacyVersions = ["2025-11-25", "2025-06-18", "2025-03-26", "2024-11-05"]
    static let metaVersion = "io.modelcontextprotocol/protocolVersion"
    static let metaCapabilities = "io.modelcontextprotocol/clientCapabilities"
    static let metaServerInfo = "io.modelcontextprotocol/serverInfo"

    var config: MCPConfig
    /// Set by a legacy `initialize`; later requests without `_meta` use it.
    private(set) var legacyVersion: String?

    public init(config: MCPConfig) { self.config = config }

    static var serverInfo: [String: Any] { ["name": "semna", "title": "Semna", "version": SemnaVersion.string] }

    static let instructions = """
    Semna works with the user's Moldovan USB signature token. You can check signatures (verify_document) and list \
    certificates. You cannot sign on the user's behalf: prepare_signing opens a document in the Semna app, where the \
    person reviews it, enters the PIN and signs. Files are only reachable inside the folders the user shared, by root name.
    """

    // MARK: transport

    /// Reads lines until end of input, answering each request on `write`.
    public func serve(readLine: () -> String?, write: (String) -> Void) {
        serve(readLine: readLine, writeLine: { write($0); return true })
    }

    /// As above, and stops as soon as a reply cannot be written, because the client has gone.
    public func serve(readLine: () -> String?, writeLine: (String) -> Bool) {
        while let line = readLine() {
            if let reply = handle(line: line), !writeLine(reply) {
                config.log("the client closed its input; stopping")
                return
            }
        }
    }

    /// One incoming line. Returns the reply line, or nil for notifications and responses.
    public func handle(line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        guard let parsed = JSON.parse(trimmed) else { return reply(error: -32700, "Parse error", id: NSNull()) }
        if parsed is [Any] { return reply(error: -32600, "Batches are not supported", id: NSNull()) }
        guard let message = parsed as? [String: Any] else { return reply(error: -32600, "Invalid request", id: NSNull()) }
        let rawID = message["id"]
        guard let method = message["method"] as? String else {
            // A response to something we sent. This server sends no requests, so it is ignored.
            if message["result"] != nil || message["error"] != nil { return nil }
            return reply(error: -32600, "Invalid request", id: rawID ?? NSNull())
        }
        guard message["jsonrpc"] as? String == "2.0" else { return reply(error: -32600, "jsonrpc must be \"2.0\"", id: rawID ?? NSNull()) }
        guard let id = rawID else {
            // Notifications: initialized, cancelled and the like need no answer.
            return nil
        }
        guard id is String || id is NSNumber, !(id is NSNull) else { return reply(error: -32600, "id must be a string or number", id: NSNull()) }
        let params = message["params"] as? [String: Any] ?? [:]
        if message["params"] != nil, !(message["params"] is [String: Any]) {
            return reply(error: -32602, "params must be an object", id: id)
        }
        switch dispatch(method: method, params: params) {
        case .success(let (result, modern)):
            var r = result
            r["resultType"] = "complete"
            if modern {
                var meta = r["_meta"] as? [String: Any] ?? [:]
                meta[Self.metaServerInfo] = Self.serverInfo
                r["_meta"] = meta
            }
            return JSON.string(["jsonrpc": "2.0", "id": id, "result": r], pretty: false)
        case .failure(let e):
            return reply(error: e.code, e.message, id: id, data: e.data)
        }
    }

    struct RPCError: Error {
        let code: Int
        let message: String
        var data: Any?
    }

    private func reply(error code: Int, _ message: String, id: Any, data: Any? = nil) -> String {
        var err: [String: Any] = ["code": code, "message": message]
        if let data { err["data"] = data }
        return JSON.string(["jsonrpc": "2.0", "id": id, "error": err], pretty: false)
    }

    // MARK: protocol

    private var supportedVersions: [String] { [Self.modernVersion] + Self.legacyVersions }

    private func dispatch(method: String, params: [String: Any]) -> Result<([String: Any], Bool), RPCError> {
        if method == "initialize" {
            let asked = params["protocolVersion"] as? String ?? ""
            let chosen = Self.legacyVersions.contains(asked) ? asked : Self.legacyVersions[0]
            legacyVersion = chosen
            config.log("initialize (legacy \(chosen))")
            return .success(([
                "protocolVersion": chosen,
                "capabilities": ["tools": ["listChanged": false]],
                "serverInfo": Self.serverInfo,
                "instructions": Self.instructions,
            ], false))
        }

        // Modern requests carry their version in _meta; legacy ones rely on the earlier initialize.
        let meta = params["_meta"] as? [String: Any]
        let modern: Bool
        if let version = meta?[Self.metaVersion] {
            guard let v = version as? String, v == Self.modernVersion else {
                return .failure(RPCError(code: -32022, message: "Unsupported protocol version",
                                         data: ["supported": supportedVersions, "requested": version]))
            }
            guard meta?[Self.metaCapabilities] is [String: Any] else {
                return .failure(RPCError(code: -32602, message: "Missing _meta \(Self.metaCapabilities)"))
            }
            modern = true
        } else if method == "server/discover" {
            modern = true
        } else if legacyVersion != nil || method == "ping" {
            modern = false
        } else {
            return .failure(RPCError(code: -32602, message:
                "Missing _meta \(Self.metaVersion). Send it with every request (protocol \(Self.modernVersion)), or call initialize first. Supported: \(supportedVersions.joined(separator: ", "))"))
        }

        switch method {
        case "server/discover":
            return .success(([
                "supportedVersions": supportedVersions,
                "capabilities": ["tools": ["listChanged": false]],
                "instructions": Self.instructions,
            ], true))
        case "ping":
            return .success(([:], modern))
        case "tools/list":
            return .success((["tools": toolDefinitions()], modern))
        case "tools/call":
            guard let name = params["name"] as? String else { return .failure(RPCError(code: -32602, message: "tools/call needs a tool name")) }
            let arguments: [String: Any]
            if let a = params["arguments"] {
                guard let obj = a as? [String: Any] else { return .failure(RPCError(code: -32602, message: "arguments must be an object")) }
                arguments = obj
            } else { arguments = [:] }
            guard toolDefinitions().contains(where: { $0["name"] as? String == name }) else {
                return .failure(RPCError(code: -32602, message: "Unknown tool: \(name)"))
            }
            return .success((callTool(name, arguments), modern))
        default:
            return .failure(RPCError(code: -32601, message: "Method not found: \(method)"))
        }
    }

    // MARK: tools

    static let rootPathSchema: [String: Any] = [
        "type": "object",
        "properties": [
            "root": ["type": "string", "description": "Name of a shared folder, as listed by the capabilities tool."],
            "path": ["type": "string", "description": "File path relative to that folder, such as contracts/offer.pdf."],
        ],
        "required": ["root", "path"],
        "additionalProperties": false,
    ]

    func toolDefinitions() -> [[String: Any]] {
        let none: [String: Any] = ["type": "object", "additionalProperties": false]
        var tools: [[String: Any]] = [
            [
                "name": "capabilities",
                "title": "Semna capabilities",
                "description": "What this Semna server can do: shared folder names, supported formats, and whether unattended signing is enabled.",
                "inputSchema": none,
                "annotations": ["readOnlyHint": true, "openWorldHint": false],
            ],
            [
                "name": "list_certificates",
                "title": "List token certificates",
                "description": "Certificates on the connected USB token: name, issuer, SHA-256, validity and usage. Public data only; no PIN is needed.",
                "inputSchema": none,
                "annotations": ["readOnlyHint": true, "openWorldHint": false],
            ],
            [
                "name": "verify_document",
                "title": "Verify a signed document",
                "description": "Checks the signatures in a PDF, XAdES (.xml) or CAdES (.p7s/.p7m) file in a shared folder. Returns a verdict (valid, invalid, untrusted, incomplete, none) and minimal signer metadata. A detached signature is checked against the file of the same name beside it.",
                "inputSchema": Self.rootPathSchema,
                "annotations": ["readOnlyHint": true, "openWorldHint": config.checkRevocation],
            ],
            [
                "name": "prepare_signing",
                "title": "Open a document for signing",
                "description": "Opens a document from a shared folder on the Semna app's Sign screen, for the person to review and sign with their token and PIN. This does not sign: it returns immediately and the human must finish in the app.",
                "inputSchema": Self.rootPathSchema,
                "annotations": ["readOnlyHint": false, "destructiveHint": false, "idempotentHint": true, "openWorldHint": false],
            ],
        ]
        if config.unattended != nil {
            var schema = Self.rootPathSchema
            var props = schema["properties"] as! [String: Any]
            props["format"] = ["type": "string", "enum": SignFormat.allCases.map(\.rawValue),
                               "description": "pades signs inside a PDF; xades writes a detached .xml signature; cades a detached .p7s."]
            schema["properties"] = props
            schema["required"] = ["root", "path", "format"]
            tools.append([
                "name": "sign_document",
                "title": "Sign a document (unattended)",
                "description": "Signs a document with the one certificate the operator allowed, using the PIN stored in the keychain. The signed copy is written to the operator's output folder, never over the original. After any failure signing stops until a person clears the lock.",
                "inputSchema": schema,
                "annotations": ["readOnlyHint": false, "destructiveHint": false, "idempotentHint": false, "openWorldHint": config.timestampServer != nil],
            ])
        }
        return tools
    }

    func callTool(_ name: String, _ args: [String: Any]) -> [String: Any] {
        let outcome: Result<[String: Any], ToolError>
        do {
            switch name {
            case "capabilities": outcome = .success(capabilitiesTool())
            case "list_certificates": outcome = .success(listCertificates())
            case "verify_document": outcome = .success(try verifyDocument(args))
            case "prepare_signing": outcome = .success(try prepareSigning(args))
            case "sign_document": outcome = .success(try signDocument(args))
            default: outcome = .failure(ToolError("unknown_tool", "Unknown tool \(name)"))
            }
        } catch let e as ToolError {
            outcome = .failure(e)
        } catch {
            let c = CLIError.from(error)
            outcome = .failure(ToolError(c.kind, c.message))
        }
        switch outcome {
        case .success(let value):
            config.log("tools/call \(name) -> ok")
            return ["content": [["type": "text", "text": JSON.string(value, pretty: false)]], "structuredContent": value, "isError": false]
        case .failure(let e):
            config.log("tools/call \(name) -> error \(e.kind)")
            let value: [String: Any] = ["ok": false, "error": ["kind": e.kind, "message": e.message]]
            return ["content": [["type": "text", "text": e.message]], "structuredContent": value, "isError": true]
        }
    }

    private func stringArg(_ args: [String: Any], _ key: String) throws -> String {
        guard let v = args[key] as? String else { throw ToolError("bad_arguments", "'\(key)' is required and must be a string.") }
        return v
    }

    private func checkKeys(_ args: [String: Any], allowed: Set<String>) throws {
        let extra = Set(args.keys).subtracting(allowed)
        guard extra.isEmpty else { throw ToolError("bad_arguments", "Unknown argument(s): \(extra.sorted().joined(separator: ", ")).") }
    }

    func capabilitiesTool() -> [String: Any] {
        var unattended: [String: Any] = ["enabled": config.unattended != nil]
        if let u = config.unattended {
            unattended["certificate_sha256"] = u.certificateSHA256
            unattended["formats"] = SignFormat.allCases.map(\.rawValue)
            unattended["timestamp"] = config.timestampServer != nil
            unattended["locked"] = SigningLock.isPresent(u)
        }
        return [
            "ok": true,
            "server": "semna",
            "version": SemnaVersion.string,
            "roots": config.roots.roots.map(\.name),
            "max_file_size_bytes": config.roots.maxFileSize,
            "verify": ["types": ["pdf", "xades", "cades"], "verdicts": VerificationResult.Verdict.allCases.map(\.rawValue),
                       "online_revocation": config.checkRevocation] as [String: Any],
            "prepare_signing": ["app_bundle_id": AppSettings.bundleIdentifier, "human_required": true] as [String: Any],
            "unattended_signing": unattended,
        ]
    }

    func listCertificates() -> [String: Any] {
        config.context.rescan()
        var seen = Set<Data>()
        let list: [[String: Any]] = config.context.certificates().filter { seen.insert($0.certificate.certificate.der).inserted }.map { c in
            var d = Format.certificate(c.certificate.certificate, personal: false)
            d["token"] = ["label": c.token.label, "pin_locked": c.token.pinLocked] as [String: Any]
            if let u = config.unattended { d["unattended_signing_allowed"] = c.certificate.certificate.sha256.hex == u.certificateSHA256 }
            return d
        }
        return ["ok": true, "token_count": config.context.scan().tokens.count, "certificates": list]
    }

    func verifyDocument(_ args: [String: Any]) throws -> [String: Any] {
        try checkKeys(args, allowed: ["root", "path"])
        let root = try stringArg(args, "root"), path = try stringArg(args, "path")
        let file = try config.roots.read(root: root, path: path)
        let roots = config.roots
        let originals = Verification.Originals(lookup: { name in
            guard let sibling = RootSet.sibling(of: path, named: name) else { return nil }
            return try? roots.read(root: root, path: sibling).data
        })
        let fileName = (path as NSString).lastPathComponent
        let result: VerificationResult
        do {
            result = try Verification.verify(file.data, fileName: fileName, originals: originals, store: config.context.trustStore,
                                             checkRevocation: config.checkRevocation)
        } catch {
            throw ToolError("unreadable", "The signature could not be read: \(CLIError.from(error).message)")
        }
        var json = result.json(file: nil, personal: false, minimal: true)
        json["root"] = root
        json["path"] = path
        json["revocation_checked_online"] = config.checkRevocation
        return json
    }

    func prepareSigning(_ args: [String: Any]) throws -> [String: Any] {
        try checkKeys(args, allowed: ["root", "path"])
        let root = try stringArg(args, "root"), path = try stringArg(args, "path")
        // Opened and checked like any read, so only a regular file inside the root ever reaches the app.
        let file = try config.roots.read(root: root, path: path)
        try config.openInApp(file.path)
        return [
            "ok": true,
            "opened": true,
            "signed": false,
            "human_action_required": true,
            "root": root,
            "path": path,
            "message": "The document is open in Semna. The person must review it there, choose the certificate, enter the PIN and sign. Nothing has been signed yet. A file that already carries signatures opens on the Verify screen instead.",
        ]
    }

    func signDocument(_ args: [String: Any]) throws -> [String: Any] {
        guard let u = config.unattended else { throw ToolError("disabled", "Unattended signing is not enabled on this server.") }
        try checkKeys(args, allowed: ["root", "path", "format"])
        let root = try stringArg(args, "root"), path = try stringArg(args, "path")
        guard let format = SignFormat(rawValue: try stringArg(args, "format")) else {
            throw ToolError("bad_arguments", "format must be pades, xades or cades.")
        }
        let document = "\(root):\(path)"
        if SigningLock.isPresent(u) {
            throw ToolError("locked", "Unattended signing is stopped: \(u.lockPath) exists after an earlier failure. A person must check what happened and delete it.")
        }
        let file = try config.roots.read(root: root, path: path)
        var request = SignRequest(inputName: (path as NSString).lastPathComponent, inputData: file.data, format: format)
        request.timestampServer = config.timestampServer
        request.reason = config.context.settings.reason
        request.location = config.context.settings.location
        do { try Signing.validate(request) } catch { throw ToolError("bad_input", CLIError.from(error).message) }

        // The token's certificate must be the pinned one before the PIN is even read.
        config.context.rescan()
        let matches = config.context.certificates().filter { $0.certificate.certificate.sha256.hex == u.certificateSHA256 }
        guard let choice = matches.first else {
            throw ToolError("certificate_not_found", "The allowed certificate (\(u.certificateSHA256.prefix(16))...) is not on a connected token. Nothing was signed.")
        }
        if choice.token.pinLocked { throw ToolError("pin_locked", "The token's PIN is locked. A person must unlock it in the Semna app.") }
        if choice.token.pinCountLow || choice.token.pinFinalTry {
            throw ToolError("pin_attempts_low", "The token reports few PIN attempts left, so unattended signing will not try. A person must sign in the app once.")
        }
        do { try Context.Purpose.sign.check(choice.certificate.certificate) } catch { throw ToolError("certificate", CLIError.from(error).message) }
        request.algorithm = Signing.algorithm(preferred: config.context.settings.algorithmName, supportsPSS: choice.token.supportsPSS)
        let output = Files.nextFree(Signing.defaultOutputName(for: request.inputName, format: format, enveloping: false), in: URL(fileURLWithPath: u.outputDir))

        var pin = try config.readPIN(u)
        defer { pin.wipe() }
        try SigningLock.acquire(u, document: document)
        do {
            try config.context.manager.verifyPIN(choice.ref, pin: pin)
            let signer = try config.context.manager.signer(for: choice.ref, pin: pin)
            let outcome = try Signing.sign(request, signer: signer, store: config.context.trustStore)
            try Files.writeNew(outcome.data, to: output, mode: 0o600)
            SigningLock.release(u)
            let cert = choice.certificate.certificate
            return [
                "ok": true,
                "signed": true,
                "output_path": output.path,
                "output_file": output.lastPathComponent,
                "format": outcome.formatName,
                "sha256": HashAlgorithm.sha256.hash(outcome.data).hex,
                "certificate_sha256": cert.sha256.hex,
                "signer_common_name": cert.subject.commonName ?? NSNull(),
                "timestamped": request.timestampServer != nil,
                "note": outcome.note ?? NSNull(),
            ]
        } catch {
            let c = CLIError.from(error)
            SigningLock.keep(u, document: document, reason: c.message, kind: c.kind)
            throw ToolError(c.kind, "\(c.message) Unattended signing is now stopped until a person deletes \(u.lockPath).")
        }
    }
}
