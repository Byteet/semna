import Foundation

/// What Semna may show in Spotlight about a document it signed: the file name, the signing date and the format.
/// Deliberately nothing else, so no signer, certificate, path, hash or document content ever leaves the history file.
public struct SpotlightEntry: Equatable, Sendable {
    public let id: UUID
    public let fileName: String
    public let date: Date
    public let format: String

    /// Documents signed on this Mac. Signatures sent back to a website are left out, as there is no file to find.
    public static func entries(from records: [SignatureRecord]) -> [SpotlightEntry] {
        records.filter { $0.origin == nil }.map { SpotlightEntry(id: $0.id, fileName: $0.documentName, date: $0.date, format: $0.format) }
    }
}
