import Foundation

/// What a command accepts. Anything else is refused, so a typo never silently changes behaviour.
public struct CommandSpec: Sendable {
    public let name: String
    /// Flags without a value, such as `--json`.
    public let flags: Set<String>
    /// Options that take one value, such as `--cert <sha256>`.
    public let options: Set<String>
    /// Options that may be given more than once.
    public let repeatable: Set<String>
    public let minPositionals: Int
    public let maxPositionals: Int

    public init(_ name: String, flags: Set<String> = [], options: Set<String> = [], repeatable: Set<String> = [],
                positionals: ClosedRange<Int> = 0...0) {
        self.name = name
        self.flags = flags.union(["json", "help"])
        // Driver and trust choices are accepted by every command that might touch a token or a signature.
        self.options = options.union(repeatable)
        self.repeatable = repeatable
        self.minPositionals = positionals.lowerBound
        self.maxPositionals = positionals.upperBound
    }
}

/// Parsed command line for one command.
public struct ParsedArguments: Equatable, Sendable {
    public var flags: Set<String> = []
    public var options: [String: [String]] = [:]
    public var positionals: [String] = []

    public init() {}

    public func has(_ flag: String) -> Bool { flags.contains(flag) }
    public func value(_ option: String) -> String? { options[option]?.last }
    public func values(_ option: String) -> [String] { options[option] ?? [] }
    public var json: Bool { has("json") }
}

public enum ArgumentParser {
    /// Option names that would carry a secret. They are refused outright with an explanation, so nobody
    /// is tempted to put a PIN in shell history or a process listing.
    static let secretOptions: Set<String> = ["pin", "puk", "password", "passphrase", "secret"]

    public static func parse(_ args: [String], spec: CommandSpec) throws -> ParsedArguments {
        var out = ParsedArguments()
        var i = 0
        var onlyPositionals = false
        while i < args.count {
            let arg = args[i]
            i += 1
            if onlyPositionals || arg == "-" || !arg.hasPrefix("-") {
                out.positionals.append(arg)
                continue
            }
            if arg == "--" { onlyPositionals = true; continue }
            if arg == "-h" { out.flags.insert("help"); continue }
            guard arg.hasPrefix("--"), arg.count > 2 else {
                throw CLIError.usage("Unknown option \(arg) for '\(spec.name)'. Options are written in full, such as --json.")
            }
            var name = String(arg.dropFirst(2))
            var inline: String?
            if let eq = name.firstIndex(of: "=") {
                inline = String(name[name.index(after: eq)...])
                name = String(name[..<eq])
            }
            if secretOptions.contains(name) {
                throw CLIError.usage("Secrets are never accepted as arguments, because other programs can read them. "
                    + "Enter the PIN at the prompt, or pipe it with --pin-stdin (passwords: --password-stdin).")
            }
            if spec.flags.contains(name) {
                if inline != nil { throw CLIError.usage("--\(name) does not take a value.") }
                out.flags.insert(name)
            } else if spec.options.contains(name) {
                let value: String
                if let inline {
                    value = inline
                } else {
                    guard i < args.count else { throw CLIError.usage("--\(name) needs a value.") }
                    value = args[i]
                    i += 1
                }
                if out.options[name] != nil, !spec.repeatable.contains(name) {
                    throw CLIError.usage("--\(name) may only be given once.")
                }
                out.options[name, default: []].append(value)
            } else {
                throw CLIError.usage("Unknown option --\(name) for '\(spec.name)'. Run 'semna \(spec.name) --help'.")
            }
        }
        if out.has("help") { return out }
        if out.positionals.count < spec.minPositionals {
            throw CLIError.usage("'\(spec.name)' needs \(spec.minPositionals == spec.maxPositionals ? "" : "at least ")\(spec.minPositionals) file argument\(spec.minPositionals == 1 ? "" : "s").")
        }
        if out.positionals.count > spec.maxPositionals {
            throw CLIError.usage("Too many arguments for '\(spec.name)': \(out.positionals.dropFirst(spec.maxPositionals).joined(separator: " "))")
        }
        return out
    }
}
