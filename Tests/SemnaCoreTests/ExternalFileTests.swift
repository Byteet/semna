import Foundation
import XCTest
@testable import SemnaCore

/// Prints a report for a real signed PDF named by SEMNA_CHECK_PDF. Skipped otherwise, so no document is ever a fixture.
final class ExternalFileTests: XCTestCase {
    func testReportOnExternalPDF() throws {
        guard let path = ProcessInfo.processInfo.environment["SEMNA_CHECK_PDF"] else { throw XCTSkip("SEMNA_CHECK_PDF not set") }
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        for r in try PDFVerifier.verify(data) {
            print("REPORT integrity=\(r.integrity) trust=\(r.trust) whole=\(r.coversWholeFile) format=\(r.format)")
            print("REPORT signedAt=\(r.signedAt.map { "\($0)" } ?? "-") tsValid=\(r.timestampValid.map { "\($0)" } ?? "-") tsAt=\(r.timestampedAt.map { "\($0)" } ?? "-")")
            print("REPORT issuer=\(r.signer?.issuer.commonName ?? "-") keyBits=\(r.signer?.keyBits ?? 0) usage=\(r.signer?.keyUsage.rawValue ?? 0)")
        }
        // The rule applied to every new timestamp, tried on tokens the national authority really issued.
        let file = try PDFFile(data: data)
        for field in try file.signatureFields() {
            guard let v = try file.resolve(field["V"])?.dictValue, let raw = v["Contents"]?.stringBytes, let contents = PDFVerifier.decodeHexString(raw),
                  let token = try CMS.parseSignedData(PDFVerifier.trimmedDER(contents)).timestampToken else { continue }
            let info = try Timestamp.parseToken(token)
            print("REPORT tsOCSP=\(info.signature.signer.ocspURL != nil) tsCRL=\(info.signature.signer.crlURLs.count)")
            print("REPORT tsAcceptedOnReceipt=\(Timestamp.isFromTrustedAuthority(token, store: .moldova)) tsEKU=\(info.signature.signer.allowsTimestamping) tsIssuer=\(info.signature.signer.issuer.commonName ?? "-") tsKeyBits=\(info.signature.signer.keyBits)")
        }
        // Real revocation data, when the file carries it, is the best test of these parsers.
        guard let dss = try file.resolve(try file.catalog().dict["DSS"])?.dictValue else { return print("REPORT dss=none") }
        let streams: (String) throws -> [Data] = { key in
            try (try file.resolve(dss[key])?.arrayValue ?? []).compactMap { try file.streamData($0) }
        }
        let ocsps = try streams("OCSPs"), crls = try streams("CRLs"), certs = try streams("Certs").compactMap { try? Certificate(der: $0) }
        let known = certs + TrustStore.moldova.certificates
        print("REPORT dss ocsps=\(ocsps.count) crls=\(crls.count) certs=\(certs.count) vriKeys=\(try file.resolve(dss["VRI"])?.dictValue?.entries.map { $0.0.count } ?? [])")
        for der in crls {
            let ok = known.contains { (try? CRLCheck.parse(der, issuer: $0)) != nil }
            let oid = (try? ASN1.parse(der).child(1).child(0).oid).flatMap { $0 } ?? "-"
            print("REPORT crl parsed=\(ok) bytes=\(der.count) alg=\(oid)")
        }
        for der in ocsps {
            var matched = false
            for c in known { for i in known where i.subjectDER == c.issuerDER && i.der != c.der {
                if (try? OCSP.parse(der, for: c, issuer: i, store: .moldova)) != nil { matched = true }
            } }
            print("REPORT ocsp parsed=\(matched) bytes=\(der.count)")
        }
    }
}
