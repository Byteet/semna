import Foundation
import SemnaCore

/// `semna mcp`: parses the operator's settings, then serves MCP on stdin and stdout until input ends.
public enum MCPCommand {
    public static let spec = CommandSpec(
        "mcp",
        flags: ["allow-unattended-signing", "online-revocation", "no-timestamp", "no-app-settings"],
        options: ["certificate-sha256", "output-dir", "pin-source", "max-file-size", "tsa"],
        repeatable: ["root", "driver", "trust-anchor"])

    public static let helpText = """
    Usage: semna mcp --root <name>=<folder> [--root ...] [options]

    Serves the Model Context Protocol on standard input and output (JSON-RPC 2.0, one message per line).
    Only files inside the folders given with --root are reachable, by root name and relative path.

      --root <name>=<abs-folder>    Share a folder (repeatable)
      --max-file-size <MiB>         Largest file read (default 32)
      --online-revocation           Let verify_document check revocation online
      --driver <path>               Use exactly this PKCS#11 driver (repeatable)
      --trust-anchor <cert>         Also trust this root certificate (repeatable)
      --no-app-settings             Ignore the Semna app's settings

    Unattended signing (sign_document) is off unless ALL of these are given:
      --allow-unattended-signing
      --certificate-sha256 <64 hex> The only certificate allowed to sign
      --output-dir <folder>         Existing folder owned by you with mode 0700; signed copies go here
      --pin-source keychain:<service>:<account>
                                    The PIN is read from the login keychain at signing time
      --tsa <url> | --no-timestamp  Timestamp server for unattended signatures (default: the app's)

    After a wrong PIN or any failure during unattended signing, <output-dir>/\(UnattendedConfig.lockName)
    stays behind and no further automatic attempt runs until a person deletes it. See docs/mcp.md.
    """

    public static func makeServer(_ arguments: [String]) throws -> MCPServer {
        let args = try ArgumentParser.parse(arguments, spec: spec)
        var maxSize = RootSet.defaultMaxFileSize
        if let m = args.value("max-file-size") {
            guard let mib = Int(m), (1...512).contains(mib) else { throw CLIError.usage("--max-file-size is in MiB, from 1 to 512.") }
            maxSize = mib << 20
        }
        let roots = try RootSet(specs: args.values("root"), maxFileSize: maxSize)
        let context = try Context.from(args)
        let unattended = try UnattendedConfig.parse(
            allow: args.has("allow-unattended-signing"), certificate: args.value("certificate-sha256"),
            outputDir: args.value("output-dir"), pinSource: args.value("pin-source"))
        if unattended == nil, args.has("no-timestamp") || args.value("tsa") != nil {
            throw CLIError.usage("--tsa and --no-timestamp only apply to unattended signing.")
        }
        var config = MCPConfig(roots: roots, context: context, unattended: unattended)
        config.checkRevocation = args.has("online-revocation")
        if let tsa = args.value("tsa") {
            guard let url = URL(string: tsa), ["http", "https"].contains(url.scheme?.lowercased() ?? ""), url.host != nil else {
                throw CLIError.usage("--tsa must be an http or https address.")
            }
        }
        config.timestampServer = args.has("no-timestamp") ? nil : (args.value("tsa") ?? context.settings.timestampServer)
        if let u = unattended, roots.roots.contains(where: { u.outputDir == $0.path || u.outputDir.hasPrefix($0.path + "/") }) {
            // Signed copies inside a shared folder could be fed back in or overwritten by other tools.
            config.log("warning: --output-dir is inside a shared root")
        }
        return MCPServer(config: config)
    }

    public static func run(_ arguments: [String], console: Console) -> Int32 {
        if arguments.contains("--help") || arguments.contains("-h") {
            console.out(helpText)
            return ExitCode.ok.rawValue
        }
        let server: MCPServer
        do {
            server = try makeServer(arguments)
        } catch {
            let e = CLIError.from(error)
            console.err("semna mcp: \(e.message)")
            return e.code.rawValue
        }
        let names = server.config.roots.roots.map(\.name).joined(separator: ", ")
        server.config.log("ready; roots: \(names.isEmpty ? "(none)" : names); unattended signing \(server.config.unattended == nil ? "off" : "ON")")
        // When the client closes its end, the write fails and serving stops: the server ends quietly with
        // status 0 instead of dying on SIGPIPE or an uncaught FileHandle exception.
        server.serve(readLine: { Swift.readLine(strippingNewline: true) }, writeLine: { line in
            StandardStream.write(line + "\n", to: STDOUT_FILENO)
        })
        server.config.context.shutdown()
        return ExitCode.ok.rawValue
    }
}
