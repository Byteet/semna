import Foundation
import libxml2

/// Thin wrapper over libxml2: safe parsing, XPath lookup and subtree canonicalisation.
final class XMLDoc {
    let doc: xmlDocPtr
    static let dsNS = "http://www.w3.org/2000/09/xmldsig#"
    static let xadesNS = "http://uri.etsi.org/01903/v1.3.2#"

    init(_ data: Data) throws {
        // XMLDSig attacks and entity expansion both start from a DOCTYPE, which signature files never need.
        if data.prefix(4096).range(of: Data("<!DOCTYPE".utf8)) != nil {
            throw SemnaError.signatureMalformed("DOCTYPE is not allowed")
        }
        // libxml2 takes an Int32 length, and Int32(_:) traps beyond 2 GB.
        guard data.count < Int(Int32.max) else { throw SemnaError.signatureMalformed("the file is too large") }
        let options = Int32(XML_PARSE_NONET.rawValue | XML_PARSE_NOERROR.rawValue | XML_PARSE_NOWARNING.rawValue)
        let parsed = data.withUnsafeBytes { raw -> xmlDocPtr? in
            xmlReadMemory(raw.bindMemory(to: CChar.self).baseAddress, Int32(raw.count), "signature.xml", nil, options)
        }
        guard let parsed else { throw SemnaError.signatureMalformed("not valid XML") }
        // The byte check above only sees an ASCII DOCTYPE in the first 4 KB. One after a long comment, or in a UTF-16
        // file, used to get through, with its entities and ID attribute declarations. The parsed tree tells for sure.
        guard parsed.pointee.intSubset == nil, parsed.pointee.extSubset == nil else {
            xmlFreeDoc(parsed)
            throw SemnaError.signatureMalformed("DOCTYPE is not allowed")
        }
        doc = parsed
    }

    deinit { xmlFreeDoc(doc) }

    /// The document as text. Every signature in these files is over canonical forms, so this cannot disturb them.
    func serialized() throws -> Data {
        var memory: UnsafeMutablePointer<xmlChar>?
        var size: Int32 = 0
        xmlDocDumpMemoryEnc(doc, &memory, &size, "UTF-8")
        guard let memory else { throw SemnaError.signatureMalformed("could not write the file") }
        defer { xmlFree(memory) }
        return Data(bytes: memory, count: Int(size))
    }

    var rootName: String? {
        xmlDocGetRootElement(doc).map { String(cString: $0.pointee.name) }
    }

    func nodes(_ expression: String, context: xmlNodePtr? = nil) -> [xmlNodePtr] {
        guard let ctx = xmlXPathNewContext(doc) else { return [] }
        defer { xmlXPathFreeContext(ctx) }
        xmlXPathRegisterNs(ctx, "ds", Self.dsNS)
        xmlXPathRegisterNs(ctx, "xades", Self.xadesNS)
        xmlXPathRegisterNs(ctx, "xades141", "http://uri.etsi.org/01903/v1.4.1#")
        if let context { ctx.pointee.node = context }
        guard let result = xmlXPathEvalExpression(expression, ctx) else { return [] }
        defer { xmlXPathFreeObject(result) }
        guard let set = result.pointee.nodesetval, let table = set.pointee.nodeTab else { return [] }
        return (0..<Int(set.pointee.nodeNr)).compactMap { table[$0] }
    }

    func first(_ expression: String, context: xmlNodePtr? = nil) -> xmlNodePtr? { nodes(expression, context: context).first }

    func text(_ node: xmlNodePtr) -> String {
        guard let c = xmlNodeGetContent(node) else { return "" }
        defer { xmlFree(c) }
        return String(cString: c)
    }

    func attribute(_ node: xmlNodePtr, _ name: String) -> String? {
        guard let c = xmlGetProp(node, name) else { return nil }
        defer { xmlFree(c) }
        return String(cString: c)
    }

    enum Method: Equatable {
        case inclusive, inclusiveComments, exclusive, exclusiveComments
        init?(uri: String) {
            switch uri {
            case "http://www.w3.org/TR/2001/REC-xml-c14n-20010315": self = .inclusive
            case "http://www.w3.org/TR/2001/REC-xml-c14n-20010315#WithComments": self = .inclusiveComments
            case "http://www.w3.org/2001/10/xml-exc-c14n#": self = .exclusive
            case "http://www.w3.org/2001/10/xml-exc-c14n#WithComments": self = .exclusiveComments
            default: return nil
            }
        }
    }

    /// Canonicalises the subtree rooted at `node`, keeping in-scope namespaces as the C14N spec requires.
    func canonicalize(_ node: xmlNodePtr, method: Method = .inclusive) throws -> Data {
        guard let buffer = xmlAllocOutputBuffer(nil) else { throw SemnaError.signatureMalformed("out of memory") }
        let isVisible: xmlC14NIsVisibleCallback = { userData, n, parent in
            guard let userData, let n else { return 0 }
            let root = userData.assumingMemoryBound(to: xmlNode.self)
            var cur: UnsafeMutablePointer<xmlNode>? = n
            if n.pointee.type == XML_NAMESPACE_DECL { cur = parent }
            while let c = cur {
                if c == root { return 1 }
                cur = c.pointee.parent
            }
            return 0
        }
        let mode = (method == .exclusive || method == .exclusiveComments) ? XML_C14N_EXCLUSIVE_1_0 : XML_C14N_1_0
        let comments: Int32 = (method == .inclusiveComments || method == .exclusiveComments) ? 1 : 0
        let rc = xmlC14NExecute(doc, isVisible, UnsafeMutableRawPointer(node), Int32(mode.rawValue), nil, comments, buffer)
        defer { xmlOutputBufferClose(buffer) }
        guard rc >= 0, let content = xmlOutputBufferGetContent(buffer) else {
            throw SemnaError.signatureMalformed("canonicalisation failed")
        }
        return Data(bytes: content, count: Int(xmlOutputBufferGetSize(buffer)))
    }
}
