import Foundation
import PDFKit
import SemnaCore
import SwiftUI

extension StampContent {
    /// The stamp text for a certificate, in the app's language. Shared by the Sign screen and website requests.
    static func make(certificate: Certificate?, reason: String, location: String, date: Date = Date()) -> StampContent {
        let f = DateFormatter()
        f.dateFormat = "yyyy.MM.dd HH:mm z"
        return StampContent(
            title: tr("stamp.title"),
            signerName: certificate?.displayName ?? "…",
            dateLine: f.string(from: date),
            detailLine: [reason, location].filter { !$0.isEmpty }.joined(separator: ", "),
            issuerLine: tr("stamp.issuer", certificate?.issuer.commonName ?? "…"))
    }
}

/// The optional stamp on PDFs signed for websites: whether it is on, and where it went last time for each site.
enum WebsiteStampPlacement {
    private static let enabledKey = "websiteStamp"
    private static let positionsKey = "websiteStampPositions"

    /// Off unless the user turned it on, so website signatures stay invisible as MoldSign makes them.
    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }

    /// The remembered spot for `origin`, fitted to this document, or the lower right of the first page.
    static func initial(for origin: String, in document: PDFDocument) -> (page: Int, rect: CGRect) {
        let size = PDFSigner.stampSize
        if let saved = (UserDefaults.standard.dictionary(forKey: positionsKey)?[origin] as? [String: Double]),
           let p = saved["page"], let x = saved["x"], let y = saved["y"], let index = validPage(p, in: document), x.isFinite, y.isFinite {
            if let page = document.page(at: index) {
                let b = page.bounds(for: .mediaBox)
                let origin = CGPoint(x: min(max(x, b.minX), b.maxX - size.width), y: min(max(y, b.minY), b.maxY - size.height))
                return (index, CGRect(origin: origin, size: size))
            }
        }
        return (0, defaultRect(in: document.page(at: 0)))
    }

    /// A remembered page number that fits this document. The preferences file can hold anything (an older version,
    /// another document, an edited file), and Int(Double) traps on NaN, infinity and huge values.
    static func validPage(_ value: Double, in document: PDFDocument) -> Int? {
        guard value.isFinite, value >= 0, value < Double(document.pageCount), value == value.rounded() else { return nil }
        return Int(value)
    }

    /// True when Semna's own PDF reader, which places the stamp when signing, finds the same pages as PDFKit, which
    /// shows the preview it is placed on. On a malformed PDF they can disagree, and the stamp could land on another
    /// page than the one shown, so then it is not offered.
    static func pagesAgree(_ data: Data, _ document: PDFDocument) -> Bool {
        let count = document.pageCount
        guard count > 0, let file = try? PDFFile(data: data) else { return false }
        return (try? file.page(at: count - 1)) != nil && (try? file.page(at: count)) == nil
    }

    /// 36 points in from the lower right corner, as the Sign screen and batches place it.
    static func defaultRect(in page: PDFPage?) -> CGRect {
        let size = PDFSigner.stampSize
        guard let b = page?.bounds(for: .mediaBox) else { return CGRect(origin: CGPoint(x: 36, y: 36), size: size) }
        return CGRect(x: max(b.maxX - size.width - 36, b.minX), y: b.minY + 36, width: size.width, height: size.height)
    }

    /// Kept per website, after a signature with a stamp succeeded there.
    static func remember(origin: String, page: Int, rect: CGRect) {
        var all = UserDefaults.standard.dictionary(forKey: positionsKey) ?? [:]
        all[origin] = ["page": Double(page), "x": Double(rect.minX), "y": Double(rect.minY)]
        UserDefaults.standard.set(all, forKey: positionsKey)
    }

    /// Forgets the spot for sites the user removed, so nothing about them lingers.
    static func forget(origin: String) {
        var all = UserDefaults.standard.dictionary(forKey: positionsKey) ?? [:]
        all[origin] = nil
        UserDefaults.standard.set(all, forKey: positionsKey)
    }
}

/// The setting, in the Websites inspector beside the other website options.
struct WebsiteStampToggle: View {
    @AppStorage("websiteStamp") private var enabled = false
    var body: some View {
        OptionToggle(title: tr("webstamp.toggle"), hint: tr("webstamp.hint"), isOn: $enabled)
    }
}
