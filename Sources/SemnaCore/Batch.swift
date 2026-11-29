import CoreGraphics
import Foundation

/// Signs many PDFs after one PIN entry. Each result stands alone, so one bad file does not lose the rest.
extension PDFVerifier {
    /// True when the document carries long-term validation data.
    public static func hasValidationData(_ data: Data) -> Bool {
        guard let file = try? PDFFile(data: data), let catalog = try? file.catalog() else { return false }
        return catalog.dict["DSS"] != nil
    }
}

public enum PDFBatch {
    public struct Result: Identifiable, Sendable {
        public let id = UUID()
        public let input: URL
        public let output: URL?
        public let outputData: Data?
        public let error: String?
    }

    /// Next free name beside the destination. Existing files are never replaced.
    public static func uniqueOutput(for input: URL, in folder: URL) -> URL {
        var n = 1
        while FileManager.default.fileExists(atPath: folder.appendingPathComponent(outputName(for: input, number: n)).path) { n += 1 }
        return folder.appendingPathComponent(outputName(for: input, number: n))
    }

    /// "report-signed.pdf" for 1, then "report-signed-2.pdf" and so on.
    static func outputName(for input: URL, number n: Int) -> String {
        let base = input.deletingPathExtension().lastPathComponent
        return n <= 1 ? "\(base)-signed.pdf" : "\(base)-signed-\(n).pdf"
    }

    /// Token and PIN problems affect every remaining file, so the batch stops rather than repeating them.
    private static func stopsBatch(_ error: Error) -> Bool {
        guard let e = error as? SemnaError else { return false }
        switch e {
        case .wrongPIN, .pinLocked, .pukLocked, .tokenRemoved, .keyNotFound, .pkcs11, .timestampFailed: return true
        default: return false
        }
    }

    /// The stamp goes in the lower right of the first page. `options.rect` is ignored.
    public static func sign(
        inputs: [URL], folder: URL, signer: TokenSigner, chain: [Certificate], options: PDFSignOptions,
        timestamp: ((Data) throws -> Data)? = nil, progress: ((Int, Int) -> Void)? = nil
    ) throws -> [Result] {
        try sign(inputs: inputs, folder: folder, signer: signer, chain: chain, options: options, timestamp: timestamp, progress: progress, beforeRename: nil)
    }

    /// `beforeRename` lets tests create a file where another writer could, between choosing a name and saving.
    static func sign(
        inputs: [URL], folder: URL, signer: TokenSigner, chain: [Certificate], options: PDFSignOptions,
        timestamp: ((Data) throws -> Data)?, progress: ((Int, Int) -> Void)?, beforeRename: ((URL) -> Void)?
    ) throws -> [Result] {
        var results: [Result] = []
        for (index, input) in inputs.enumerated() {
            progress?(index, inputs.count)
            do {
                let data = try Data(contentsOf: input)
                var o = options
                o.pageIndex = 0
                o.rect = nil
                if options.stamp != nil {
                    let box = try PDFFile(data: data).page(at: 0).mediaBox
                    guard box.count == 4 else { throw SemnaError.pdfMalformed("page size") }
                    let size = PDFSigner.stampSize
                    o.rect = CGRect(x: max(box[2] - size.width - 36, box[0]), y: box[1] + 36, width: size.width, height: size.height)
                }
                let signed = try PDFSigner.sign(data, signer: signer, chain: chain, options: o, timestamp: timestamp)
                options.progress?(.saving)
                // Not uniqueOutput then an .atomic write: a file appearing between the two would be replaced.
                let output = try NewFile.write(signed, in: folder, name: { outputName(for: input, number: $0) }, beforeRename: beforeRename)
                results.append(Result(input: input, output: output, outputData: signed, error: nil))
            } catch {
                if stopsBatch(error) {
                    // A failure on the very first file goes back to the PIN sheet, which knows how to recover.
                    if results.isEmpty { throw error }
                    let why = (error as? LocalizedError)?.errorDescription ?? "\(error)"
                    results.append(contentsOf: inputs[index...].map { Result(input: $0, output: nil, outputData: nil, error: why) })
                    break
                }
                results.append(Result(input: input, output: nil, outputData: nil, error: (error as? LocalizedError)?.errorDescription ?? "\(error)"))
            }
        }
        progress?(inputs.count, inputs.count)
        return results
    }
}

extension PDFVerifier {
    /// The exact bytes that a signature covers, which is the document as it stood when signed.
    public static func signedRevision(of data: Data, length: Int) -> Data? {
        guard length > 0, length <= data.count else { return nil }
        return Data(data.prefix(length))
    }

    public static func hasSignatures(_ data: Data) -> Bool {
        guard let file = try? PDFFile(data: data), let fields = try? file.signatureFields() else { return false }
        return !fields.isEmpty
    }
}
