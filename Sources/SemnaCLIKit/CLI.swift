import Foundation
import SemnaCore

public enum SemnaVersion {
    /// Matches CFBundleShortVersionString in Resources/Info.plist. scripts/package-cli.sh checks this.
    public static let string = "1.0.0"
}

/// The `semna` command line. `run` never exits the process itself, so tests can call it directly.
public enum SemnaCLI {
    static let tokenOptions: Set<String> = ["driver", "trust-anchor"]
    static let common: Set<String> = ["no-app-settings"]

    public static let specs: [String: CommandSpec] = [
        "drivers": CommandSpec("drivers", flags: common, repeatable: ["driver"]),
        "tokens": CommandSpec("tokens", flags: common, repeatable: ["driver"]),
        "certs": CommandSpec("certs", flags: common, options: ["token"], repeatable: ["driver"]),
        "export-cert": CommandSpec("export-cert", flags: common.union(["pem"]), options: ["cert", "out", "token"], repeatable: ["driver"]),
        "sign": CommandSpec("sign",
                            flags: common.union(["no-timestamp", "ltv", "xades-c", "enveloping", "stamp", "pin-stdin"]),
                            options: ["format", "cert", "token", "reason", "location", "tsa", "page"],
                            repeatable: tokenOptions, positionals: 1...2),
        "verify": CommandSpec("verify", flags: common.union(["online-revocation"]), options: ["original"], repeatable: ["trust-anchor"], positionals: 1...1),
        "encrypt": CommandSpec("encrypt", flags: common.union(["password-stdin"]), options: ["cert"], positionals: 2...2),
        "decrypt": CommandSpec("decrypt", flags: common.union(["password-stdin", "token", "pin-stdin"]), options: ["cert"],
                               repeatable: ["driver"], positionals: 2...2),
        "capabilities": CommandSpec("capabilities"),
        "version": CommandSpec("version"),
    ]

    public static func run(_ arguments: [String], console: Console = .standard) -> Int32 {
        guard let first = arguments.first else {
            console.out(usageText)
            return ExitCode.ok.rawValue
        }
        switch first {
        case "--version", "-V", "version":
            if arguments.dropFirst().contains("--json") {
                console.out(JSON.string(["ok": true, "name": "semna", "version": SemnaVersion.string]))
            } else {
                console.out("semna \(SemnaVersion.string)")
            }
            return ExitCode.ok.rawValue
        case "--help", "-h", "help":
            if arguments.count > 1, let text = help[arguments[1]] { console.out(text) } else { console.out(usageText) }
            return ExitCode.ok.rawValue
        case "mcp":
            return MCPCommand.run(Array(arguments.dropFirst()), console: console)
        default: break
        }
        guard let spec = specs[first] else {
            console.err("semna: unknown command '\(first)'. Run 'semna --help'.")
            return ExitCode.usage.rawValue
        }
        let rest = Array(arguments.dropFirst())
        let wantsJSON = rest.contains("--json")
        do {
            let args = try ArgumentParser.parse(rest, spec: spec)
            if args.has("help") {
                console.out(help[first] ?? usageText)
                return ExitCode.ok.rawValue
            }
            let commands = Commands(console: console, args: args)
            return try commands.run(first).rawValue
        } catch {
            let e = CLIError.from(error)
            if wantsJSON {
                console.out(JSON.string(["ok": false, "error": ["code": Int(e.code.rawValue), "kind": e.kind, "message": e.message]]))
            }
            console.err("semna: \(e.message)")
            return e.code.rawValue
        }
    }

    public static let usageText = """
    semna \(SemnaVersion.string) - sign and verify documents with Moldovan STISC USB tokens

    Usage: semna <command> [options]

    Commands:
      drivers                       Token drivers found, and where
      tokens                        Connected tokens
      certs [--token <serial>]      Certificates on the connected tokens
      export-cert --cert <sha256> --out <file.cer> [--pem]
      sign <input> [output] [--format pades|xades|cades] [--cert <sha256>] [--no-timestamp]
           [--ltv] [--xades-c] [--enveloping] [--stamp] [--page <n>] [--reason <text>] [--location <text>]
      verify <file> [--original <file-or-folder>] [--online-revocation]
      encrypt <in> <out> [--password-stdin | --cert <recipient.cer>]
      decrypt <in> <out> [--password-stdin | --token [--cert <sha256>]]
      capabilities                  What this build supports (use --json)
      mcp --root <name>=<folder>    Run as an MCP server on stdin/stdout (see docs/mcp.md)

    Common options:
      --json                        Machine-readable output on stdout
      --driver <path>               Use exactly this PKCS#11 driver (repeatable) instead of the search
      --trust-anchor <cert>         Also trust this root certificate (repeatable; for test PKIs)
      --no-app-settings             Ignore the Semna app's settings (drivers, timestamp server, reason)
      --pin-stdin                   Read the PIN from the first line of standard input

    The PIN is asked on the terminal with echo off, or read with --pin-stdin. It is never accepted as an
    argument or environment variable, and a wrong PIN is never retried.

    Exit codes: 0 ok/valid, 1 usage or input error, 2 signature invalid/untrusted/incomplete/none,
    3 wrong PIN or password, 4 PIN locked, 5 no driver/token/certificate, 6 timestamp or network failure,
    7 certificate expired/revoked/unusable.
    """

    static let help: [String: String] = [
        "drivers": "Usage: semna drivers [--json] [--driver <path>]...\n\nLists the token drivers Semna looks for, where each was found, and whether it loads.\nExit 5 when no driver loads.",
        "tokens": "Usage: semna tokens [--json] [--driver <path>]...\n\nLists connected tokens. Exit 5 when none is connected.",
        "certs": "Usage: semna certs [--token <serial-or-label>] [--json] [--driver <path>]...\n\nLists certificates with SHA-256, validity and usage. Exit 5 when none is found.",
        "export-cert": "Usage: semna export-cert --cert <sha256> --out <file.cer> [--pem] [--token <serial>]\n\nWrites the certificate (DER by default). Never overwrites.",
        "sign": """
        Usage: semna sign <input> [output] [options]

          --format pades|xades|cades   Default: pades for a PDF, xades otherwise
          --cert <sha256>              Certificate to sign with (full hash or a unique prefix of 8+ digits).
                                       Optional when the token holds exactly one signing certificate.
          --token <serial-or-label>    Only look at this token
          --no-timestamp               Sign without a timestamp (default: timestamped)
          --tsa <url>                  Timestamp server (default: the app's setting, else \(Timestamp.defaultServer))
          --ltv                        PAdES: add long-term validation data (PAdES-LT)
          --xades-c                    XAdES: add complete certificate and revocation references (XAdES-C)
          --enveloping                 XAdES: put the file inside the signature; CAdES: attached .p7m
          --stamp [--page <n>]         PAdES: visible stamp in the lower right of page n (default 1)
          --reason <text> --location <text>
          --pin-stdin                  Read the PIN from standard input instead of the terminal

        The output defaults to the app's name beside the input (report-signed.pdf, report.docx.p7s,
        report-signature.xml), numbered if taken. An existing file is never overwritten.
        """,
        "verify": """
        Usage: semna verify <file> [--original <file-or-folder>] [--online-revocation] [--trust-anchor <cert>] [--json]

        Checks a signed PDF, XAdES (.xml) or CAdES (.p7s/.p7m) file. A detached signature needs the signed
        file: by default it is looked up beside the signature; --original points at it or at its folder.
        Revocation is checked online only with --online-revocation.

        The verdict is one of: valid, invalid, untrusted, incomplete, none. Exit 0 only for valid.
        In JSON, "ok" only says the check ran; read "verdict" (or "valid").
        """,
        "encrypt": "Usage: semna encrypt <in> <out> [--password-stdin | --cert <recipient.cer>]\n\nPassword files use MoldSign's format; certificate files are CMS enveloped data (.p7m).\nWithout an option the password is asked twice on the terminal.",
        "decrypt": "Usage: semna decrypt <in> <out> [--password-stdin | --token [--cert <sha256>] [--pin-stdin]]\n\nWithout an option, a file encrypted for a certificate uses the token and anything else asks for the password.",
        "capabilities": "Usage: semna capabilities [--json]",
        "mcp": MCPCommand.helpText,
    ]
}

/// One command run.
struct Commands {
    let console: Console
    let args: ParsedArguments

    func run(_ name: String) throws -> ExitCode {
        switch name {
        case "drivers": return try drivers()
        case "tokens": return try tokens()
        case "certs": return try certs()
        case "export-cert": return try exportCert()
        case "sign": return try sign()
        case "verify": return try verify()
        case "encrypt": return try encrypt()
        case "decrypt": return try decrypt()
        case "capabilities": return capabilities()
        default: throw CLIError.usage("Unknown command \(name)")
        }
    }

    private func emit(_ json: [String: Any], _ text: () -> String) {
        if args.json { console.out(JSON.string(json)) } else { console.out(text()) }
    }

    // MARK: drivers, tokens, certificates

    func drivers() throws -> ExitCode {
        let ctx = try Context.from(args)
        defer { ctx.shutdown() }
        let statuses = ctx.scan().drivers
        func state(_ s: DriverStatus.State) -> (String, String?) {
            switch s {
            case .ready: ("ready", nil)
            case .missing: ("missing", nil)
            case .noNativeSlice(let a): ("wrong_architecture", "built for \(a)")
            case .failed(let why): ("failed", why)
            }
        }
        let list: [[String: Any]] = statuses.map { d in
            let (s, detail) = state(d.state)
            return [
                "file": d.file, "vendor": d.vendor ?? NSNull(), "path": d.path.isEmpty ? NSNull() : d.path,
                "state": s, "detail": detail ?? NSNull(), "source": d.source?.rawValue ?? NSNull(),
                "cryptoki": d.cryptoki ?? NSNull(), "slots": d.slotCount, "refused": d.refused, "issue": d.lastIssue ?? NSNull(),
            ]
        }
        let ready = statuses.contains { $0.state == .ready }
        emit([
            "ok": true, "drivers": list, "any_ready": ready,
            "search": ctx.explicitDrivers.isEmpty ? "automatic" : "explicit",
            "driver_folder": ctx.settings.driverFolder ?? NSNull(),
        ]) {
            var lines: [String] = []
            for (d, j) in zip(statuses, list) {
                let s = j["state"] as! String
                var line = "\(s.padding(toLength: 18, withPad: " ", startingAt: 0)) \(d.file)"
                if let v = d.vendor { line += " (\(v))" }
                if !d.path.isEmpty { line += "\n                   \(d.path)" + (d.source.map { " [\($0.rawValue)]" } ?? "") }
                if d.state == .ready { line += "  Cryptoki \(d.cryptoki ?? "?"), \(d.slotCount) slot\(d.slotCount == 1 ? "" : "s")" }
                if let detail = j["detail"] as? String { line += "\n                   \(detail)" }
                for r in d.refused { line += "\n                   not loaded (this account can change it): \(r)" }
                lines.append(line)
            }
            if !ready { lines.append("\nNo driver loaded. Install your token's driver, or pass --driver <path>.") }
            return lines.joined(separator: "\n")
        }
        return ready ? .ok : .noToken
    }

    func tokens() throws -> ExitCode {
        let ctx = try Context.from(args)
        defer { ctx.shutdown() }
        let tokens = ctx.scan().tokens
        let list: [[String: Any]] = tokens.map { t in
            [
                "label": t.label, "manufacturer": t.manufacturer, "model": t.model, "serial": t.serial,
                "driver": t.driver, "slot": Int(t.slot), "reader": t.reader,
                "pin_locked": t.pinLocked, "pin_count_low": t.pinCountLow, "pin_final_try": t.pinFinalTry, "puk_locked": t.pukLocked,
                "min_pin": t.minPin, "max_pin": t.maxPin, "supports_pss": t.supportsPSS,
                "certificates": t.certificates.count,
            ]
        }
        emit(["ok": true, "tokens": list]) {
            if tokens.isEmpty { return "No token found. Connect the token and check 'semna drivers'." }
            return tokens.map { t in
                var s = "\(t.label) - \(t.manufacturer) \(t.model), serial \(t.serial)\n  driver \(t.driver), slot \(t.slot), \(t.certificates.count) certificate\(t.certificates.count == 1 ? "" : "s")"
                if t.pinLocked { s += "\n  PIN LOCKED: unlock it with the PUK in the Semna app" }
                else if t.pinFinalTry { s += "\n  PIN: one attempt left" }
                else if t.pinCountLow { s += "\n  PIN: few attempts left" }
                return s
            }.joined(separator: "\n")
        }
        return tokens.isEmpty ? .noToken : .ok
    }

    func certs() throws -> ExitCode {
        let ctx = try Context.from(args)
        defer { ctx.shutdown() }
        var seen = Set<Data>()
        let choices = ctx.certificates(token: args.value("token")).filter { seen.insert($0.certificate.certificate.der).inserted }
        let list: [[String: Any]] = choices.map { c in
            var d = Format.certificate(c.certificate.certificate)
            d["token"] = ["label": c.token.label, "serial": c.token.serial]
            d["label"] = c.certificate.label ?? NSNull()
            return d
        }
        emit(["ok": true, "certificates": list]) {
            if choices.isEmpty { return "No certificates found." }
            return choices.map { c in
                let cert = c.certificate.certificate
                var use: [String] = []
                if cert.keyUsage.contains(.keyCertSign) { use.append("CA") } else {
                    if cert.canSign { use.append("sign") }
                    if cert.canDecrypt { use.append("decrypt") }
                }
                let expiry = cert.isExpired ? "EXPIRED \(Format.isoString(cert.notAfter))" : "valid until \(Format.isoString(cert.notAfter)) (\(cert.daysUntilExpiry()) days)"
                return "\(cert.displayName)\n  SHA-256 \(cert.sha256.hex)\n  issuer \(cert.issuer.commonName ?? cert.issuer.rfc2253)\n  \(expiry); \(use.joined(separator: ", "))\n  token \(c.token.label) (\(c.token.serial))"
            }.joined(separator: "\n")
        }
        return choices.isEmpty ? .noToken : .ok
    }

    func exportCert() throws -> ExitCode {
        guard let sha = args.value("cert") else { throw CLIError.usage("export-cert needs --cert <sha256>. See 'semna certs'.") }
        guard let out = args.value("out") else { throw CLIError.usage("export-cert needs --out <file>.") }
        let url = URL(fileURLWithPath: out)
        if Files.exists(url.path) { throw CLIError.usage("\(url.path) already exists. Semna never overwrites files.", kind: "exists") }
        let ctx = try Context.from(args)
        defer { ctx.shutdown() }
        let choice = try ctx.choose(sha256: sha, token: args.value("token"), purpose: .export)
        let cert = choice.certificate.certificate
        try Files.writeNew(args.has("pem") ? Data(CertificateFile.pem(cert).utf8) : cert.der, to: url)
        emit(["ok": true, "output": url.path, "sha256": cert.sha256.hex, "encoding": args.has("pem") ? "pem" : "der"]) {
            "Saved \(cert.displayName) to \(url.path)"
        }
        return .ok
    }

    // MARK: signing

    func sign() throws -> ExitCode {
        let inputPath = args.positionals[0]
        let inputURL = URL(fileURLWithPath: inputPath).standardizedFileURL
        let data = try Files.readRegular(inputURL.path)
        let format: SignFormat
        if let f = args.value("format") {
            guard let parsed = SignFormat(rawValue: f.lowercased()) else { throw CLIError.usage("--format must be pades, xades or cades.") }
            format = parsed
        } else {
            format = Signing.defaultFormat(for: data)
        }
        let ctx = try Context.from(args)
        defer { ctx.shutdown() }
        var request = SignRequest(inputName: inputURL.lastPathComponent, inputData: data, format: format)
        request.timestampServer = args.has("no-timestamp") ? nil : (args.value("tsa") ?? ctx.settings.timestampServer)
        request.longTerm = args.has("ltv")
        request.completeReferences = args.has("xades-c")
        request.enveloping = args.has("enveloping")
        request.stamp = args.has("stamp")
        if let p = args.value("page") {
            guard let n = Int(p), n >= 1 else { throw CLIError.usage("--page must be a page number starting at 1.") }
            guard request.stamp else { throw CLIError.usage("--page only places the visible stamp; add --stamp.") }
            request.page = n - 1
        }
        request.reason = args.value("reason") ?? ctx.settings.reason
        request.location = args.value("location") ?? ctx.settings.location

        let output: URL
        if args.positionals.count > 1 {
            output = URL(fileURLWithPath: args.positionals[1]).standardizedFileURL
            if Files.exists(output.path) { throw CLIError.usage("\(output.path) already exists. Semna never overwrites files.", kind: "exists") }
        } else {
            output = Files.nextFree(Signing.defaultOutputName(for: request.inputName, format: format, enveloping: request.enveloping),
                                    in: inputURL.deletingLastPathComponent())
        }
        guard output.path != inputURL.path else { throw CLIError.usage("The output must be a different file from the input.") }
        try Signing.validate(request)

        let choice = try ctx.choose(sha256: args.value("cert"), token: args.value("token"), purpose: .sign)
        if choice.token.pinLocked { throw CLIError(.pinLocked, "The PIN of token \(choice.token.label) is locked. Unlock it with the PUK in the Semna app.") }
        request.algorithm = Signing.algorithm(preferred: ctx.settings.algorithmName, supportsPSS: choice.token.supportsPSS)
        let cert = choice.certificate.certificate

        var pin = try readPIN(for: choice)
        defer { pin.wipe() }
        // One login to check the PIN before any document work. A wrong PIN stops here, untried again.
        try ctx.manager.verifyPIN(choice.ref, pin: pin)
        let signer = try ctx.manager.signer(for: choice.ref, pin: pin)
        let outcome = try Signing.sign(request, signer: signer, store: ctx.trustStore)
        try Files.writeNew(outcome.data, to: output)
        if let note = outcome.note { console.err("semna: \(note)") }
        emit([
            "ok": true, "output": output.path, "format": outcome.formatName, "sha256": HashAlgorithm.sha256.hash(outcome.data).hex,
            "timestamped": request.timestampServer != nil, "algorithm": request.algorithm.name,
            "certificate": ["sha256": cert.sha256.hex, "common_name": cert.subject.commonName ?? NSNull()] as [String: Any],
            "note": outcome.note ?? NSNull(),
        ]) {
            "Signed \(request.inputName) as \(outcome.formatName) with \(cert.displayName)\nSaved \(output.path)"
        }
        return .ok
    }

    private func readPIN(for choice: Context.Choice) throws -> Data {
        if args.has("pin-stdin") { return try SecretReader.read(prompt: "", from: .standardInput) }
        var prompt = "PIN for \(choice.token.label)"
        if choice.token.pinFinalTry { prompt += " (LAST attempt before the PIN locks)" }
        else if choice.token.pinCountLow { prompt += " (few attempts left)" }
        return try SecretReader.read(prompt: prompt + ": ", from: .terminal)
    }

    // MARK: verification

    func verify() throws -> ExitCode {
        let url = URL(fileURLWithPath: args.positionals[0]).standardizedFileURL
        let data = try Files.readRegular(url.path)
        let ctx = try Context.from(args)
        let folder = url.deletingLastPathComponent()
        var originals = Verification.Originals(lookup: { name in try? Files.readRegular(folder.appendingPathComponent(name).path) })
        if let original = args.value("original") {
            let o = URL(fileURLWithPath: original).standardizedFileURL
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: o.path, isDirectory: &isDir) else { throw CLIError.usage("Not found: \(o.path)") }
            if isDir.boolValue {
                originals = Verification.Originals(lookup: { name in try? Files.readRegular(o.appendingPathComponent(name).path) })
            } else {
                originals = Verification.Originals(explicit: (o.lastPathComponent, try Files.readRegular(o.path)))
            }
        }
        let result = try Verification.verify(data, fileName: url.lastPathComponent, originals: originals, store: ctx.trustStore,
                                             checkRevocation: args.has("online-revocation"))
        var json = result.json(file: url.path)
        json["revocation_checked_online"] = args.has("online-revocation")
        emit(json) { verifyText(result, file: url) }
        return result.exitCode
    }

    private func verifyText(_ result: VerificationResult, file: URL) -> String {
        var lines = ["Verdict: \(result.verdict.rawValue.uppercased())  (\(file.lastPathComponent))"]
        if result.verdict == .none { lines.append("No signature found.") }
        for (i, r) in result.reports.enumerated() {
            let s = VerificationResult.status(of: r)
            var line = "#\(i + 1) \(s.status.rawValue) - \(result.formatName(r))"
            if let signer = r.signer { line += ", \(signer.displayName) (\(signer.issuer.commonName ?? ""))" }
            if let of = r.counterSignatureOf { line += ", counter-signs #\(of + 1)" }
            lines.append(line)
            if let at = r.signedAt { lines.append("   signed \(Format.isoString(at))") }
            if let ts = r.timestampValid { lines.append("   timestamp \(ts ? "valid" : "NOT valid")\(r.timestampedAt.map { ", \(Format.isoString($0))" } ?? "")") }
            if case .untrusted(let why) = r.trust { lines.append("   certificate not trusted: \(why)") }
            if case .unreadable(let why) = r.integrity { lines.append("   \(why)") }
            if case .altered = r.integrity { lines.append("   THE SIGNED CONTENT HAS CHANGED") }
            for w in s.warnings {
                switch w {
                case "changed_after_signing": lines.append("   the file was changed after this signature (later revisions)")
                case "changed_after_signing_validation_data": lines.append("   later revisions follow, including validation data")
                case "certificate_expired_no_timestamp": lines.append("   the certificate has expired and there is no timestamp")
                default: lines.append("   \(w)")
                }
            }
        }
        if result.carriesContent { lines.append("The signed file is inside this signature.") }
        return lines.joined(separator: "\n")
    }

    // MARK: encryption

    func encrypt() throws -> ExitCode {
        let input = URL(fileURLWithPath: args.positionals[0]).standardizedFileURL
        let output = URL(fileURLWithPath: args.positionals[1]).standardizedFileURL
        if Files.exists(output.path) { throw CLIError.usage("\(output.path) already exists. Semna never overwrites files.", kind: "exists") }
        if args.has("password-stdin"), args.value("cert") != nil { throw CLIError.usage("Choose either --password-stdin or --cert, not both.") }
        let data = try Files.readRegular(input.path)
        let result: Data
        let method: String
        if let certPath = args.value("cert") {
            let recipient = try CertificateFile.read(URL(fileURLWithPath: certPath))
            guard recipient.isRSA else { throw CLIError(.certificate, "Only RSA certificates can receive encrypted files.") }
            if recipient.isExpired { throw CLIError(.certificate, "The recipient's certificate expired on \(Format.isoString(recipient.notAfter)).", kind: "expired") }
            guard recipient.canDecrypt else { throw CLIError(.certificate, "The recipient's certificate is not meant for encryption.") }
            result = try CMS.envelop(data, recipient: recipient)
            method = "certificate"
        } else {
            var password = try readPassword(confirm: true)
            defer { password.wipe() }
            guard let text = String(data: password, encoding: .utf8) else { throw CLIError.usage("The password must be UTF-8 text.") }
            result = try PasswordCrypto.encrypt(data, password: text)
            method = "password"
        }
        try Files.writeNew(result, to: output)
        emit(["ok": true, "output": output.path, "method": method]) { "Encrypted to \(output.path)" }
        return .ok
    }

    func decrypt() throws -> ExitCode {
        let input = URL(fileURLWithPath: args.positionals[0]).standardizedFileURL
        let output = URL(fileURLWithPath: args.positionals[1]).standardizedFileURL
        if Files.exists(output.path) { throw CLIError.usage("\(output.path) already exists. Semna never overwrites files.", kind: "exists") }
        if args.has("password-stdin"), args.has("token") { throw CLIError.usage("Choose either --password-stdin or --token, not both.") }
        if args.has("pin-stdin"), args.has("password-stdin") { throw CLIError.usage("--pin-stdin goes with --token.") }
        let data = try Files.readRegular(input.path)
        let recipients = (try? CMS.recipients(of: data)) ?? []
        let useToken = args.has("token") || args.has("pin-stdin") || args.value("cert") != nil || (!args.has("password-stdin") && !recipients.isEmpty)
        let plain: Data
        if useToken {
            let ctx = try Context.from(args)
            defer { ctx.shutdown() }
            let choice: Context.Choice
            if let sha = args.value("cert") {
                choice = try ctx.choose(sha256: sha, purpose: .decrypt)
            } else {
                let mine = ctx.certificates().filter { c in
                    recipients.contains { $0.issuerDER == c.certificate.certificate.issuerDER && $0.serial == c.certificate.certificate.serialDER }
                }
                guard let hit = mine.first else {
                    if ctx.scan().tokens.isEmpty { throw CLIError(.noToken, "No token found.") }
                    throw CLIError(.usage, "This file was not encrypted for a certificate on the connected token.", kind: "not_a_recipient")
                }
                choice = hit
            }
            if choice.token.pinLocked { throw CLIError(.pinLocked, "The PIN of token \(choice.token.label) is locked.") }
            var pin = try readPIN(for: choice)
            defer { pin.wipe() }
            try ctx.manager.verifyPIN(choice.ref, pin: pin)
            let signer = try ctx.manager.signer(for: choice.ref, pin: pin)
            plain = try CMS.openEnvelope(data, signer: signer)
        } else {
            var password = try readPassword(confirm: false)
            defer { password.wipe() }
            guard let text = String(data: password, encoding: .utf8) else { throw CLIError.usage("The password must be UTF-8 text.") }
            plain = try PasswordCrypto.decrypt(data, password: text)
            try Self.checkPadding(file: data, plain: plain)
        }
        // Decrypted content is private, so only this account may read it.
        try Files.writeNew(plain, to: output, mode: 0o600)
        emit(["ok": true, "output": output.path, "method": useToken ? "token" : "password"]) { "Decrypted to \(output.path)" }
        return .ok
    }

    /// MoldSign's password format has no authentication tag; only the PKCS#7 padding shows a wrong password.
    /// Valid padding always removes at least one byte, so a result as long as the ciphertext means the
    /// padding was not valid. Some CommonCrypto versions return such data as success instead of failing.
    static func checkPadding(file: Data, plain: Data) throws {
        let header = 16 + 16 + 64
        guard file.count > header, (file.count - header) % 16 == 0 else { return }
        let tag = Data(file[(file.startIndex + 32)..<(file.startIndex + header)])
        guard PasswordCrypto.keySizes.contains(where: { HashAlgorithm.sha512.hash(Data(String($0).utf8)) == tag }) else { return }
        if plain.count >= file.count - header { throw SemnaError.wrongPassword }
    }

    private func readPassword(confirm: Bool) throws -> Data {
        if args.has("password-stdin") { return try SecretReader.read(prompt: "", from: .standardInput) }
        var first = try SecretReader.read(prompt: "Password: ", from: .terminal)
        guard confirm else { return first }
        var second = try SecretReader.read(prompt: "Repeat password: ", from: .terminal)
        defer { second.wipe() }
        guard first == second else { first.wipe(); throw CLIError.usage("The passwords do not match.") }
        return first
    }

    // MARK: capabilities

    func capabilities() -> ExitCode {
        let json = Capabilities.json()
        emit(json) {
            """
            semna \(SemnaVersion.string)
            Sign: PAdES (B, T, LT, visible stamp), XAdES (BES, T, C; detached or enveloping), CAdES (BES, T; .p7s or .p7m)
            Verify: PDF, XAdES, CAdES; verdicts valid, invalid, untrusted, incomplete, none
            Encrypt/decrypt: MoldSign password files, CMS for a certificate (decrypt with the token)
            MCP: semna mcp (protocol \(MCPServer.modernVersion), and \(MCPServer.legacyVersions.joined(separator: ", ")))
            Run 'semna capabilities --json' for the full list, including exit codes.
            """
        }
        return .ok
    }
}

enum Capabilities {
    static func json() -> [String: Any] {
        var codes: [String: String] = [:]
        for c in ExitCode.allCases { codes[String(c.rawValue)] = c.meaning }
        return [
            "ok": true,
            "name": "semna",
            "version": SemnaVersion.string,
            "commands": ["drivers", "tokens", "certs", "export-cert", "sign", "verify", "encrypt", "decrypt", "capabilities", "mcp"],
            "sign": [
                "formats": SignFormat.allCases.map(\.rawValue),
                "levels": ["PAdES-B", "PAdES-T", "PAdES-LT", "XAdES-BES", "XAdES-T", "XAdES-C", "CAdES-BES", "CAdES-T"],
                "timestamp_default": true,
                "default_timestamp_server": Timestamp.defaultServer,
                "visible_stamp": true,
                "algorithms": SignatureAlgorithm.available(pss: true).map(\.name),
            ] as [String: Any],
            "verify": [
                "types": ["pdf", "xades", "cades"],
                "verdicts": VerificationResult.Verdict.allCases.map(\.rawValue),
                "online_revocation": "opt-in",
            ] as [String: Any],
            "encrypt": ["password", "certificate"],
            "decrypt": ["password", "token"],
            "pin_input": ["terminal", "stdin"],
            "exit_codes": codes,
            "mcp": [
                "transport": "stdio",
                "protocol_versions": [MCPServer.modernVersion] + MCPServer.legacyVersions,
                "tools": ["capabilities", "list_certificates", "verify_document", "prepare_signing", "sign_document"],
            ] as [String: Any],
        ]
    }
}
