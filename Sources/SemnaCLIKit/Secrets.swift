import Darwin
import Foundation
import SemnaCore

/// Reads PINs and passwords. Only from the terminal, with echo off, or from standard input when the caller
/// asked for that. Never from arguments or environment variables.
public enum SecretReader {
    public enum Source: Sendable { case terminal, standardInput }

    /// Longest secret accepted. Token PINs are far shorter; this only bounds the read.
    static let limit = 1024

    public static func read(prompt: String, from source: Source) throws -> Data {
        switch source {
        case .terminal: return try readTerminal(prompt: prompt)
        case .standardInput: return try readLine(fd: STDIN_FILENO)
        }
    }

    /// One line from a file descriptor, byte by byte so nothing past the newline is consumed.
    static func readLine(fd: Int32) throws -> Data {
        var out = Data()
        var byte: UInt8 = 0
        while true {
            let n = Darwin.read(fd, &byte, 1)
            if n < 0 {
                if errno == EINTR { continue }
                out.wipe()
                throw CLIError.usage("Could not read the secret from standard input.")
            }
            if n == 0 || byte == 10 { break }
            out.append(byte)
            if out.count > limit { out.wipe(); throw CLIError.usage("The secret on standard input is too long.") }
        }
        if out.last == 13 { out.removeLast() }
        guard !out.isEmpty else { throw CLIError.usage("Nothing was given on standard input.") }
        return out
    }

    /// Prompts on the controlling terminal with echo off. Fails when there is no terminal, instead of
    /// quietly reading from a pipe the user did not mean.
    static func readTerminal(prompt: String) throws -> Data {
        var buffer = [CChar](repeating: 0, count: limit + 2)
        defer { memset_s(&buffer, buffer.count, 0, buffer.count) }
        guard readpassphrase(prompt, &buffer, buffer.count, RPP_REQUIRE_TTY) != nil else {
            throw CLIError.usage("No terminal to ask for the secret. Pipe it with --pin-stdin or --password-stdin instead.")
        }
        let length = strlen(buffer)
        guard length > 0 else { throw CLIError.usage("Nothing was entered.") }
        return buffer.withUnsafeBufferPointer { Data(bytes: $0.baseAddress!, count: length) }
    }

    public static func isTerminal() -> Bool { isatty(STDIN_FILENO) == 1 }
}
