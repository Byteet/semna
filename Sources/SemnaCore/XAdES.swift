import Foundation
import libxml2

public struct XAdESFile {
    public let name: String
    public let data: Data
    public let mimeType: String
    public init(name: String, data: Data, mimeType: String = "application/octet-stream") {
        self.name = name; self.data = data; self.mimeType = mimeType
    }
}

/// XAdES signatures in MoldSign's container shape: a SignatureHolder root with one ds:Signature per signer,
/// RSA-SHA256, inclusive C14N, and files referenced by name (detached) or carried as base64 (embedded).
public enum XAdES {
    public enum Packaging: String, CaseIterable, Identifiable, Sendable {
        case detached, embedded
        public var id: String { rawValue }
    }

    private static let c14nURI = "http://www.w3.org/TR/2001/REC-xml-c14n-20010315"
    private static let base64URI = "http://www.w3.org/2000/09/xmldsig#base64"

    private static func esc(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
    }

    /// Local time with its offset, as MoldSign writes the signing time.
    private static func signingTime(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXX"
        return f.string(from: d)
    }

    private static let declaration = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"no\"?>"

    private static func isoDate(_ d: Date) -> String {
        let f = ISO8601DateFormatter()
        f.timeZone = TimeZone(identifier: "UTC")
        return f.string(from: d)
    }

    /// Creates a signature file, or adds a co-signature when `existing` is an earlier signature file.
    public static func sign(
        files: [XAdESFile], packaging: Packaging, signer: TokenSigner, existing: Data? = nil, signingDate: Date = Date(),
        algorithm: SignatureAlgorithm = .standard,
        timestamp: ((Data) throws -> Data)? = nil,
        validation: RevocationCollector? = nil,
        progress: SigningProgress? = nil
    ) throws -> Data {
        guard !files.isEmpty else { throw SemnaError.refused("No files were selected.") }
        // Gathered first, so a revoked certificate stops before the token is ever asked to sign.
        if validation != nil { progress?(.longTerm) }
        let references = try validation.map { try completeReferences(for: signer.certificate, collector: $0) }
        let uid = UUID().uuidString.lowercased()
        let sigID = "Signature-\(uid)", propsID = "SignedProperties-\(uid)", valueID = "SignatureValue-\(uid)"
        let propsToken = "@@PROPS-\(uid)@@", valueToken = "@@VALUE-\(uid)@@", unsignedToken = "<!--UNSIGNED-\(uid)-->"
        let cert = signer.certificate

        var referenceXML = ""
        var objects = ""
        var objectTokens: [(id: String, token: String)] = []
        var formats = ""
        for (i, f) in files.enumerated() {
            // MoldSign's names for embedded data, with no suffix for a single file.
            let refID = packaging == .embedded ? "SignedFile-Reference-\(uid)-\(esc(f.name))" : "Reference-\(uid)-\(i)"
            let digest = algorithm.hash.hash(f.data).base64EncodedString()
            switch packaging {
            case .detached:
                referenceXML += "<ds:Reference Id=\"\(refID)\" URI=\"\(esc(percentEncoded(f.name)))\"><ds:DigestMethod Algorithm=\"\(algorithm.hash.digestURI)\"/><ds:DigestValue>\(digest)</ds:DigestValue></ds:Reference>"
            case .embedded:
                let objectID = i == 0 ? "FileObject-\(uid)" : "FileObject-\(uid)-\(i)"
                // MoldSign's shape: no transforms, so the digest covers the canonicalised ds:Object itself.
                let token = "@@OBJECT-\(uid)-\(i)@@"
                objectTokens.append((objectID, token))
                referenceXML += "<ds:Reference Id=\"\(refID)\" URI=\"#\(objectID)\"><ds:DigestMethod Algorithm=\"\(algorithm.hash.digestURI)\"/><ds:DigestValue>\(token)</ds:DigestValue></ds:Reference>"
                objects += "<ds:Object Encoding=\"UTF-8\" Id=\"\(objectID)\">\(f.data.base64EncodedString())</ds:Object>"
            }
            // MoldSign leaves the # off for embedded data.
            formats += "<xades:DataObjectFormat ObjectReference=\"\(packaging == .embedded ? "" : "#")\(refID)\"><xades:Description>\(esc(f.name))</xades:Description><xades:MimeType>\(esc(f.mimeType))</xades:MimeType></xades:DataObjectFormat>"
        }
        // MoldSign's SHA-1 signatures use it here too, and a site expecting that shape may check for it.
        let certificateHash: HashAlgorithm = algorithm.hash == .sha1 ? .sha1 : .sha256
        let signedProps = "<xades:SignedProperties Id=\"\(propsID)\"><xades:SignedSignatureProperties><xades:SigningTime>\(signingTime(signingDate))</xades:SigningTime><xades:SigningCertificate><xades:Cert><xades:CertDigest><ds:DigestMethod Algorithm=\"\(certificateHash.digestURI)\"/><ds:DigestValue>\(certificateHash.hash(cert.der).base64EncodedString())</ds:DigestValue></xades:CertDigest><xades:IssuerSerial><ds:X509IssuerName>\(esc(cert.issuer.signatureText))</ds:X509IssuerName><ds:X509SerialNumber>\(cert.serialDecimal)</ds:X509SerialNumber></xades:IssuerSerial></xades:Cert></xades:SigningCertificate></xades:SignedSignatureProperties><xades:SignedDataObjectProperties\(packaging == .embedded ? " Id=\"SignedDataObjectProperties-\(uid)\"" : "")>\(formats)</xades:SignedDataObjectProperties></xades:SignedProperties>"
        // MoldSign also uses the comment-preserving form and lists the properties first for embedded signatures.
        let infoMethod = packaging == .embedded ? XMLDoc.Method.inclusiveComments : .inclusive
        let infoURI = packaging == .embedded ? c14nURI + "#WithComments" : c14nURI
        let propsReference = packaging == .embedded
            ? "<ds:Reference Id=\"SignedProperties-Reference-\(uid)\" Type=\"http://uri.etsi.org/01903#SignedProperties\" URI=\"#\(propsID)\"><ds:DigestMethod Algorithm=\"\(algorithm.hash.digestURI)\"/><ds:DigestValue>\(propsToken)</ds:DigestValue></ds:Reference>"
            : "<ds:Reference Type=\"http://uri.etsi.org/01903#SignedProperties\" URI=\"#\(propsID)\"><ds:Transforms><ds:Transform Algorithm=\"\(c14nURI)\"/></ds:Transforms><ds:DigestMethod Algorithm=\"\(algorithm.hash.digestURI)\"/><ds:DigestValue>\(propsToken)</ds:DigestValue></ds:Reference>"
        let allReferences = packaging == .embedded ? propsReference + referenceXML : referenceXML + propsReference
        let embeddedIDs = packaging == .embedded
        let signedInfo = "<ds:SignedInfo\(embeddedIDs ? " Id=\"SignedInfo-\(uid)\"" : "")><ds:CanonicalizationMethod Algorithm=\"\(infoURI)\"/><ds:SignatureMethod Algorithm=\"\(algorithm.xmlURI)\"/>\(allReferences)</ds:SignedInfo>"
        var signature = "<ds:Signature xmlns:ds=\"\(XMLDoc.dsNS)\" Id=\"\(sigID)\">\(signedInfo)<ds:SignatureValue Id=\"\(valueID)\">\(valueToken)</ds:SignatureValue><ds:KeyInfo\(embeddedIDs ? " Id=\"KeyInfo-\(uid)\"" : "")><ds:X509Data><ds:X509Certificate>\(cert.der.base64EncodedString())</ds:X509Certificate></ds:X509Data></ds:KeyInfo><ds:Object><xades:QualifyingProperties xmlns:xades=\"\(XMLDoc.xadesNS)\" Target=\"#\(sigID)\">\(signedProps)\(unsignedToken)</xades:QualifyingProperties></ds:Object>\(objects)</ds:Signature>"

        // As in MoldSign, one signature is the document's root, and the holder only appears for a second one.
        func document(_ sig: String) throws -> String {
            guard let existing else { return declaration + sig }
            guard var text = String(data: existing, encoding: .utf8) else {
                throw SemnaError.signatureMalformed("the existing file is not a signature container")
            }
            if let close = text.range(of: "</SignatureHolder>", options: .backwards) {
                text.insert(contentsOf: sig, at: close.lowerBound)
                return text
            }
            guard try XMLDoc(existing).rootName == "Signature", let start = text.range(of: "<ds:Signature") ?? text.range(of: "<Signature") else {
                throw SemnaError.signatureMalformed("the existing file is not a signature container")
            }
            let head = String(text[..<start.lowerBound]), body = String(text[start.lowerBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            return head + "<SignatureHolder>" + body + sig + "</SignatureHolder>"
        }

        var parsed = try XMLDoc(Data(try document(signature).utf8))
        for object in objectTokens {
            guard let node = parsed.first("//ds:Object[@Id='\(object.id)']") else { throw SemnaError.signatureMalformed("embedded data") }
            signature = signature.replacingOccurrences(of: object.token, with: algorithm.hash.hash(try parsed.canonicalize(node)).base64EncodedString())
        }
        parsed = try XMLDoc(Data(try document(signature).utf8))
        guard let propsNode = parsed.first("//xades:SignedProperties[@Id='\(propsID)']") else { throw SemnaError.signatureMalformed("properties") }
        let propsDigest = algorithm.hash.hash(try parsed.canonicalize(propsNode)).base64EncodedString()
        signature = signature.replacingOccurrences(of: propsToken, with: propsDigest)

        parsed = try XMLDoc(Data(try document(signature).utf8))
        guard let infoNode = parsed.first("//ds:Signature[@Id='\(sigID)']/ds:SignedInfo") else { throw SemnaError.signatureMalformed("signed info") }
        progress?(.signing)
        let value = try signer.sign(try parsed.canonicalize(infoNode, method: infoMethod), algorithm: algorithm)
        signature = signature.replacingOccurrences(of: valueToken, with: value.base64EncodedString())

        var unsignedProperties = references ?? ""
        if let timestamp {
            parsed = try XMLDoc(Data(try document(signature).utf8))
            guard let valueNode = parsed.first("//ds:SignatureValue[@Id='\(valueID)']") else { throw SemnaError.signatureMalformed("signature value") }
            progress?(.timestamp)
            let token = try timestamp(try parsed.canonicalize(valueNode))
            unsignedProperties = timestampXML(token, id: uid) + unsignedProperties
        }
        let unsigned = unsignedProperties.isEmpty ? "" : "<xades:UnsignedProperties><xades:UnsignedSignatureProperties>\(unsignedProperties)</xades:UnsignedSignatureProperties></xades:UnsignedProperties>"
        signature = signature.replacingOccurrences(of: unsignedToken, with: unsigned)
        return Data(try document(signature).utf8)
    }

    /// The block MoldSign's timestamp step writes.
    private static func timestampXML(_ token: Data, id: String) -> String {
        "<xades:SignatureTimeStamp Id=\"SignatureTimeStamp-\(id)\"><ds:CanonicalizationMethod Algorithm=\"\(c14nURI)\"/><xades:EncapsulatedTimeStamp Encoding=\"http://uri.etsi.org/01903/v1.2.2#DER\">\(token.base64EncodedString())</xades:EncapsulatedTimeStamp></xades:SignatureTimeStamp>"
    }

    private static let sha256URI = "http://www.w3.org/2001/04/xmlenc#sha256"

    private static func digestXML(_ data: Data) -> String {
        "<ds:DigestMethod Algorithm=\"\(sha256URI)\"/><ds:DigestValue>\(HashAlgorithm.sha256.hash(data).base64EncodedString())</ds:DigestValue>"
    }

    /// XAdES-C: references to every certificate in the path and to the revocation data checked for them.
    /// As in MoldSign, signing stops if no revocation data can be found for the signer.
    static func completeReferences(for signer: Certificate, collector: RevocationCollector) throws -> String {
        var ocsp: [RevocationEvidence.OCSP] = [], crl: [RevocationEvidence.CRL] = []
        for certificate in collector.path(for: signer) {
            let evidence = try collector.collect(for: certificate)
            if certificate == signer, evidence.isEmpty { throw SemnaError.revocationUnavailable }
            ocsp += evidence.ocsp
            crl += evidence.crl
        }
        var issuers: [Certificate] = []
        var current = signer
        while issuers.count < 8, current.issuerDER != current.subjectDER, let next = collector.issuer(of: current) {
            issuers.append(next)
            current = next
        }
        let certificates = issuers.map { c in
            "<xades:Cert><xades:CertDigest>\(digestXML(c.der))</xades:CertDigest><xades:IssuerSerial><ds:X509IssuerName>\(esc(c.issuer.signatureText))</ds:X509IssuerName><ds:X509SerialNumber>\(c.serialDecimal)</ds:X509SerialNumber></xades:IssuerSerial></xades:Cert>"
        }.joined()
        let crlXML = crl.map { r in
            "<xades:CRLRef><xades:DigestAlgAndValue>\(digestXML(r.der))</xades:DigestAlgAndValue><xades:CRLIdentifier><xades:Issuer>\(esc(r.issuer.signatureText))</xades:Issuer><xades:IssueTime>\(isoDate(r.thisUpdate))</xades:IssueTime>\(r.number.map { "<xades:Number>\($0)</xades:Number>" } ?? "")</xades:CRLIdentifier></xades:CRLRef>"
        }.joined()
        let ocspXML = ocsp.map { r -> String in
            let responder: String
            if let der = r.responderNameDER, let node = try? ASN1.parse(der) {
                responder = "<xades:ByName>\(esc(DistinguishedName(node: node).signatureText))</xades:ByName>"
            } else {
                responder = "<xades:ByKey>\((r.responderKeyHash ?? Data()).base64EncodedString())</xades:ByKey>"
            }
            return "<xades:OCSPRef><xades:OCSPIdentifier><xades:ResponderID>\(responder)</xades:ResponderID><xades:ProducedAt>\(isoDate(r.producedAt))</xades:ProducedAt></xades:OCSPIdentifier><xades:DigestAlgAndValue>\(digestXML(r.der))</xades:DigestAlgAndValue></xades:OCSPRef>"
        }.joined()
        let uid = UUID().uuidString.lowercased()
        return "<xades:CompleteCertificateRefs Id=\"CompleteCertificateRefs-\(uid)\"><xades:CertRefs>\(certificates)</xades:CertRefs></xades:CompleteCertificateRefs><xades:CompleteRevocationRefs Id=\"CompleteRevocationRefs-\(uid)\">\(crlXML.isEmpty ? "" : "<xades:CRLRefs>\(crlXML)</xades:CRLRefs>")\(ocspXML.isEmpty ? "" : "<xades:OCSPRefs>\(ocspXML)</xades:OCSPRefs>")</xades:CompleteRevocationRefs>"
    }

    private static let topLevel = "//ds:Signature[not(ancestor::xades:CounterSignature)]"
    private static let unsignedPath = "ds:Object/xades:QualifyingProperties/xades:UnsignedProperties/xades:UnsignedSignatureProperties"

    /// Adds a counter-signature, which signs another person's signature rather than the document.
    public static func counterSign(_ data: Data, target index: Int, signer: TokenSigner, signingDate: Date = Date(), algorithm: SignatureAlgorithm = .standard,
                                   timestamp: ((Data) throws -> Data)? = nil) throws -> Data {
        let base = try XMLDoc(data)
        let top = base.nodes(topLevel)
        guard top.indices.contains(index) else { throw SemnaError.signatureMalformed("no such signature") }
        let target = top[index]
        guard let valueNode = base.first("ds:SignatureValue", context: target),
              let properties = base.first("ds:Object/xades:QualifyingProperties", context: target) else { throw SemnaError.cannotCounterSign }
        // The timestamp covers this element, so an identifier may only be added where there is no timestamp.
        let uid = UUID().uuidString.lowercased()
        var targetID = base.attribute(valueNode, "Id")
        if targetID == nil {
            guard base.first("\(unsignedPath)/xades:SignatureTimeStamp", context: target) == nil else { throw SemnaError.cannotCounterSign }
            targetID = "SignatureValue-\(uid)-target"
            xmlSetProp(valueNode, "Id", targetID)
        }
        let marker = "COUNTERSIGN-\(uid)"
        var open = "<xades:CounterSignature xmlns:xades=\"\(XMLDoc.xadesNS)\">", close = "</xades:CounterSignature>"
        let comment = xmlNewDocComment(base.doc, marker)
        if let holder = base.first(unsignedPath, context: target) {
            xmlAddChild(holder, comment)
        } else if let holder = base.first("xades:UnsignedProperties", context: properties) {
            xmlAddChild(holder, comment)
            open = "<xades:UnsignedSignatureProperties xmlns:xades=\"\(XMLDoc.xadesNS)\">" + open
            close += "</xades:UnsignedSignatureProperties>"
        } else {
            xmlAddChild(properties, comment)
            open = "<xades:UnsignedProperties xmlns:xades=\"\(XMLDoc.xadesNS)\"><xades:UnsignedSignatureProperties>" + open
            close += "</xades:UnsignedSignatureProperties></xades:UnsignedProperties>"
        }
        let serialized = String(decoding: try base.serialized(), as: UTF8.self)
        let slot = "<!--\(marker)-->"
        guard serialized.contains(slot) else { throw SemnaError.signatureMalformed("could not place the counter-signature") }
        func document(_ sig: String) -> Data { Data(serialized.replacingOccurrences(of: slot, with: open + sig + close).utf8) }

        let cert = signer.certificate
        let sigID = "Signature-\(uid)", propsID = "SignedProperties-\(uid)", valueID = "SignatureValue-\(uid)"
        let propsToken = "@@PROPS-\(uid)@@", valueToken = "@@VALUE-\(uid)@@", unsignedToken = "<!--UNSIGNED-\(uid)-->", counteredToken = "@@COUNTERED-\(uid)@@"
        let signedProps = "<xades:SignedProperties Id=\"\(propsID)\"><xades:SignedSignatureProperties><xades:SigningTime>\(signingTime(signingDate))</xades:SigningTime><xades:SigningCertificate><xades:Cert><xades:CertDigest>\(digestXML(cert.der))</xades:CertDigest><xades:IssuerSerial><ds:X509IssuerName>\(esc(cert.issuer.signatureText))</ds:X509IssuerName><ds:X509SerialNumber>\(cert.serialDecimal)</ds:X509SerialNumber></xades:IssuerSerial></xades:Cert></xades:SigningCertificate></xades:SignedSignatureProperties></xades:SignedProperties>"
        let transforms = "<ds:Transforms><ds:Transform Algorithm=\"\(c14nURI)\"/></ds:Transforms><ds:DigestMethod Algorithm=\"\(algorithm.hash.digestURI)\"/>"
        let info = "<ds:SignedInfo><ds:CanonicalizationMethod Algorithm=\"\(c14nURI)\"/><ds:SignatureMethod Algorithm=\"\(algorithm.xmlURI)\"/><ds:Reference Type=\"http://uri.etsi.org/01903#CountersignedSignature\" URI=\"#\(esc(targetID ?? ""))\">\(transforms)<ds:DigestValue>\(counteredToken)</ds:DigestValue></ds:Reference><ds:Reference Type=\"http://uri.etsi.org/01903#SignedProperties\" URI=\"#\(propsID)\">\(transforms)<ds:DigestValue>\(propsToken)</ds:DigestValue></ds:Reference></ds:SignedInfo>"
        var signature = "<ds:Signature xmlns:ds=\"\(XMLDoc.dsNS)\" Id=\"\(sigID)\">\(info)<ds:SignatureValue Id=\"\(valueID)\">\(valueToken)</ds:SignatureValue><ds:KeyInfo><ds:X509Data><ds:X509Certificate>\(cert.der.base64EncodedString())</ds:X509Certificate></ds:X509Data></ds:KeyInfo><ds:Object><xades:QualifyingProperties xmlns:xades=\"\(XMLDoc.xadesNS)\" Target=\"#\(sigID)\">\(signedProps)\(unsignedToken)</xades:QualifyingProperties></ds:Object></ds:Signature>"

        signature = signature.replacingOccurrences(of: counteredToken, with: algorithm.hash.hash(try base.canonicalize(valueNode)).base64EncodedString())
        var parsed = try XMLDoc(document(signature))
        guard let propsNode = parsed.first("//xades:SignedProperties[@Id='\(propsID)']") else { throw SemnaError.signatureMalformed("properties") }
        signature = signature.replacingOccurrences(of: propsToken, with: algorithm.hash.hash(try parsed.canonicalize(propsNode)).base64EncodedString())
        parsed = try XMLDoc(document(signature))
        guard let infoNode = parsed.first("//ds:Signature[@Id='\(sigID)']/ds:SignedInfo") else { throw SemnaError.signatureMalformed("signed info") }
        let value = try signer.sign(try parsed.canonicalize(infoNode), algorithm: algorithm)
        signature = signature.replacingOccurrences(of: valueToken, with: value.base64EncodedString())
        var unsigned = ""
        if let timestamp {
            parsed = try XMLDoc(document(signature))
            guard let node = parsed.first("//ds:SignatureValue[@Id='\(valueID)']") else { throw SemnaError.signatureMalformed("signature value") }
            unsigned = "<xades:UnsignedProperties><xades:UnsignedSignatureProperties>\(timestampXML(try timestamp(try parsed.canonicalize(node)), id: uid))</xades:UnsignedSignatureProperties></xades:UnsignedProperties>"
        }
        signature = signature.replacingOccurrences(of: unsignedToken, with: unsigned)
        return document(signature)
    }

    /// Removes one signature from a file holding several, under the same rules as MoldSign.
    public static func removeSignature(_ data: Data, index: Int) throws -> Data {
        let doc = try XMLDoc(data)
        let top = doc.nodes(topLevel)
        guard top.indices.contains(index) else { throw SemnaError.signatureMalformed("no such signature") }
        guard top.count > 1 else { throw SemnaError.onlySignature }
        guard doc.first("\(unsignedPath)/xades:CounterSignature", context: top[index]) == nil else { throw SemnaError.counterSigned }
        xmlUnlinkNode(top[index])
        xmlFreeNode(top[index])
        return try doc.serialized()
    }

    private static func percentEncoded(_ name: String) -> String {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/:?#")
        return name.addingPercentEncoding(withAllowedCharacters: allowed) ?? name
    }

    private static func fileName(fromURI uri: String) -> String {
        var s = uri
        if s.hasPrefix("file:/") { s = String(s.dropFirst(6)) }
        s = s.removingPercentEncoding ?? s
        return (s as NSString).lastPathComponent
    }

    /// File names a signature file refers to outside itself.
    public static func externalFiles(in data: Data) throws -> [String] {
        let doc = try XMLDoc(data)
        var names: [String] = []
        for r in doc.nodes("//ds:Signature/ds:SignedInfo/ds:Reference") {
            guard let uri = doc.attribute(r, "URI"), !uri.hasPrefix("#"), !uri.isEmpty else { continue }
            let name = fileName(fromURI: uri)
            if !names.contains(name) { names.append(name) }
        }
        return names
    }

    public static func looksLikeSignature(_ data: Data) -> Bool {
        guard let doc = try? XMLDoc(data) else { return false }
        return !doc.nodes("//ds:Signature").isEmpty
    }

    public static func verify(_ data: Data, files: [String: Data], trust store: TrustStore = .moldova, checkRevocation: Bool = false) throws -> [SignatureReport] {
        let doc = try XMLDoc(data)
        let signatures = doc.nodes(topLevel)
        guard !signatures.isEmpty else { throw SemnaError.signatureMalformed("no signature found") }
        var reports: [SignatureReport] = []
        func read(_ node: xmlNodePtr, name: String, parent: xmlNodePtr?, topIndex: Int) {
            var report = SignatureReport(fieldName: name, integrity: .unreadable("no data"), trust: .unknown, format: "XML")
            if parent == nil { report.signatureIndex = topIndex } else { report.counterSignatureOf = topIndex }
            let counters = doc.nodes("\(unsignedPath)/xades:CounterSignature/ds:Signature", context: node)
            report.hasCounterSignatures = !counters.isEmpty
            do {
                try check(node, doc: doc, files: files, store: store, revocation: checkRevocation, countersigned: parent, report: &report)
            } catch {
                report.integrity = .unreadable((error as? LocalizedError)?.errorDescription ?? "\(error)")
            }
            reports.append(report)
            // Counter-signatures may themselves be counter-signed, and a hostile file could nest them endlessly.
            guard reports.count < 200 else { return }
            for (i, counter) in counters.enumerated() { read(counter, name: "\(name).\(i + 1)", parent: node, topIndex: topIndex) }
        }
        for (index, node) in signatures.enumerated() { read(node, name: "Signature \(index + 1)", parent: nil, topIndex: index) }
        return reports
    }

    private static func base64(_ s: String) -> Data? {
        Data(base64Encoded: s.filter { !$0.isWhitespace })
    }

    private static func hash(forDigestURI uri: String) -> HashAlgorithm? {
        switch uri {
        case "http://www.w3.org/2000/09/xmldsig#sha1": .sha1
        case "http://www.w3.org/2001/04/xmlenc#sha256": .sha256
        case "http://www.w3.org/2001/04/xmldsig-more#sha384": .sha384
        case "http://www.w3.org/2001/04/xmlenc#sha512": .sha512
        default: nil
        }
    }

    private static func check(_ sig: xmlNodePtr, doc: XMLDoc, files: [String: Data], store: TrustStore, revocation: Bool, countersigned: xmlNodePtr?, report: inout SignatureReport) throws {
        guard let info = doc.first("ds:SignedInfo", context: sig),
              let c14n = doc.first("ds:CanonicalizationMethod", context: info).flatMap({ doc.attribute($0, "Algorithm") }).flatMap(XMLDoc.Method.init),
              let methodURI = doc.first("ds:SignatureMethod", context: info).flatMap({ doc.attribute($0, "Algorithm") }),
              let valueNode = doc.first("ds:SignatureValue", context: sig),
              let value = base64(doc.text(valueNode)),
              let certNode = doc.first("ds:KeyInfo/ds:X509Data/ds:X509Certificate", context: sig),
              let certDER = base64(doc.text(certNode)) else {
            throw SemnaError.signatureMalformed("incomplete signature")
        }
        let cert = try Certificate(der: certDER)
        report.signer = cert
        guard let method = SignatureAlgorithm(xmlURI: methodURI) else { throw SemnaError.signatureMalformed("unsupported signature method") }

        var intact = cert.verify(signature: value, over: try doc.canonicalize(info, method: c14n), algorithm: method)
        var coversProps = false
        var coversCountersigned = false
        let countersignedValue = countersigned.flatMap { doc.first("ds:SignatureValue", context: $0) }
        for reference in doc.nodes("ds:Reference", context: info) {
            guard let digestURI = doc.first("ds:DigestMethod", context: reference).flatMap({ doc.attribute($0, "Algorithm") }),
                  let hash = hash(forDigestURI: digestURI),
                  let want = doc.first("ds:DigestValue", context: reference).flatMap({ base64(doc.text($0)) }) else {
                throw SemnaError.signatureMalformed("incomplete reference")
            }
            let uri = doc.attribute(reference, "URI") ?? ""
            let transforms = doc.nodes("ds:Transforms/ds:Transform", context: reference).compactMap { doc.attribute($0, "Algorithm") }
            let content: Data
            if uri.hasPrefix("#") {
                let id = String(uri.dropFirst())
                // Duplicate IDs are how signature wrapping attacks work, so they are refused outright.
                let matches = doc.nodes("//*[@Id='\(id.replacingOccurrences(of: "'", with: ""))' or @ID='\(id.replacingOccurrences(of: "'", with: ""))']")
                guard matches.count == 1, let target = matches.first else { throw SemnaError.signatureMalformed("reference target is missing or duplicated") }
                if transforms.contains(base64URI) {
                    guard let decoded = base64(doc.text(target)) else { throw SemnaError.signatureMalformed("bad embedded data") }
                    content = decoded
                } else {
                    let method = transforms.compactMap(XMLDoc.Method.init).last ?? .inclusive
                    content = try doc.canonicalize(target, method: method)
                }
                if doc.attribute(reference, "Type") == "http://uri.etsi.org/01903#SignedProperties" { coversProps = true }
                if doc.attribute(reference, "Type") == "http://uri.etsi.org/01903#CountersignedSignature", target == countersignedValue { coversCountersigned = true }
            } else {
                let name = fileName(fromURI: uri)
                report.referencedFiles.append(name)
                guard let provided = files[name] else { throw SemnaError.refused("The signed file \(name) is needed to check this signature.") }
                content = provided
            }
            if hash.hash(content) != want { intact = false }
        }

        // A counter-signature that does not sign the signature it sits under proves nothing about it.
        if countersigned != nil, !coversCountersigned { intact = false }
        report.format = coversProps ? "XAdES-BES" : "XML-DSig"
        report.algorithmName = method.name
        var evaluationDate = Date()
        if let t = doc.first("ds:Object/xades:QualifyingProperties/xades:SignedProperties/xades:SignedSignatureProperties/xades:SigningTime", context: sig) {
            let f = ISO8601DateFormatter()
            if let d = f.date(from: doc.text(t)) { report.signedAt = d; evaluationDate = d }
        }
        // The signing certificate named in the signed properties must be the one that actually signed.
        if let d = doc.first("ds:Object/xades:QualifyingProperties/xades:SignedProperties/xades:SignedSignatureProperties/xades:SigningCertificate/xades:Cert/xades:CertDigest", context: sig),
           let uri = doc.first("ds:DigestMethod", context: d).flatMap({ doc.attribute($0, "Algorithm") }),
           let h = hash(forDigestURI: uri),
           let want = doc.first("ds:DigestValue", context: d).flatMap({ base64(doc.text($0)) }),
           h.hash(cert.der) != want {
            intact = false
        }
        if let ts = doc.first("\(unsignedPath)/xades:SignatureTimeStamp", context: sig),
           let tokenNode = doc.first("xades:EncapsulatedTimeStamp", context: ts),
           let token = base64(doc.text(tokenNode)) {
            report.format = "XAdES-T"
            let method = doc.first("ds:CanonicalizationMethod", context: ts).flatMap { doc.attribute($0, "Algorithm") }.flatMap(XMLDoc.Method.init) ?? .inclusive
            let t = Timestamp.evaluate(token, covers: try doc.canonicalize(valueNode, method: method), store: store, checkRevocation: revocation)
            report.timestampValid = t.valid
            report.timestampedAt = t.time
            if t.valid, let time = t.time { evaluationDate = time }
        }
        if doc.first("\(unsignedPath)/xades:CompleteCertificateRefs", context: sig) != nil, doc.first("\(unsignedPath)/xades:CompleteRevocationRefs", context: sig) != nil {
            report.format = "XAdES-C"
        }
        report.integrity = intact ? .intact : .altered
        switch store.evaluate(cert, at: evaluationDate, checkRevocation: revocation) {
        case .trusted: report.trust = .trusted
        case .untrusted(let why): report.trust = .untrusted(why)
        }
    }
}
