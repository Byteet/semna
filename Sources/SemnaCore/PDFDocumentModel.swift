import Compression
import Foundation

/// Minimal PDF object model. Strings and names keep their raw bytes so unchanged data round-trips exactly.
public indirect enum PDFObject: Equatable {
    case null
    case bool(Bool)
    case number(String)
    case name(String)
    case string(Data)     // Raw token, delimiters included.
    case array([PDFObject])
    case dict(PDFDict)
    case ref(Int, Int)

    func serialize(into o: inout Data) {
        switch self {
        case .null: o.append(contentsOf: "null".utf8)
        case .bool(let b): o.append(contentsOf: (b ? "true" : "false").utf8)
        case .number(let n): o.append(contentsOf: n.utf8)
        case .name(let n): o.append(contentsOf: "/\(n)".utf8)
        case .string(let s): o.append(s)
        case .array(let a):
            o.append(UInt8(ascii: "["))
            for (i, v) in a.enumerated() {
                if i > 0 { o.append(UInt8(ascii: " ")) }
                v.serialize(into: &o)
            }
            o.append(UInt8(ascii: "]"))
        case .dict(let d): d.serialize(into: &o)
        case .ref(let n, let g): o.append(contentsOf: "\(n) \(g) R".utf8)
        }
    }

    /// The lexer accepts anything Double reads as a number, including "1e400", "inf" and "nan". Converting those with
    /// Int(_:) traps, so a hostile PDF could crash Semna; Int(exactly:) turns them into nil instead.
    var intValue: Int? { if case .number(let s) = self { return Int(s) ?? Double(s).flatMap { Int(exactly: $0.rounded(.towardZero)) } } else { return nil } }
    /// Only finite numbers, so an infinite or NaN page size never reaches the stamp geometry.
    var doubleValue: Double? { if case .number(let s) = self { return Double(s).flatMap { $0.isFinite ? $0 : nil } } else { return nil } }
    var nameValue: String? { if case .name(let s) = self { return s } else { return nil } }
    var arrayValue: [PDFObject]? { if case .array(let a) = self { return a } else { return nil } }
    var dictValue: PDFDict? { if case .dict(let d) = self { return d } else { return nil } }
    var refValue: (Int, Int)? { if case .ref(let n, let g) = self { return (n, g) } else { return nil } }
    var stringBytes: Data? { if case .string(let s) = self { return s } else { return nil } }
}

public struct PDFDict: Equatable {
    public var entries: [(key: String, value: PDFObject)] = []
    public init(_ entries: [(String, PDFObject)] = []) { self.entries = entries.map { (key: $0.0, value: $0.1) } }
    public static func == (a: PDFDict, b: PDFDict) -> Bool {
        a.entries.count == b.entries.count && zip(a.entries, b.entries).allSatisfy { $0.key == $1.key && $0.value == $1.value }
    }
    public subscript(key: String) -> PDFObject? {
        get { entries.last { $0.key == key }?.value }
        set {
            entries.removeAll { $0.key == key }
            if let newValue { entries.append((key: key, value: newValue)) }
        }
    }
    func serialize(into o: inout Data) {
        o.append(contentsOf: "<<".utf8)
        for e in entries {
            o.append(contentsOf: "/\(e.key) ".utf8)
            e.value.serialize(into: &o)
            o.append(UInt8(ascii: " "))
        }
        o.append(contentsOf: ">>".utf8)
    }
}

struct PDFLexer {
    let data: Data
    var pos: Int
    private let end: Int

    /// Offsets come from the file itself, so one outside the data (negative, past the end, or large enough to overflow)
    /// starts the lexer at the end, where every read fails cleanly instead of indexing out of bounds.
    init(_ data: Data, at pos: Int = 0) {
        self.data = data
        self.pos = pos >= 0 && pos <= data.count ? data.startIndex + pos : data.endIndex
        end = data.endIndex
    }

    static func isSpace(_ c: UInt8) -> Bool { c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32 }
    static func isDelim(_ c: UInt8) -> Bool { "()<>[]{}/%".utf8.contains(c) }

    mutating func skipSpace() {
        while pos < end {
            let c = data[pos]
            if Self.isSpace(c) { pos += 1 }
            else if c == UInt8(ascii: "%") {
                while pos < end, data[pos] != 10, data[pos] != 13 { pos += 1 }
            } else { break }
        }
    }

    mutating func keyword() -> String? {
        skipSpace()
        let s = pos
        while pos < end, !Self.isSpace(data[pos]), !Self.isDelim(data[pos]) { pos += 1 }
        return pos > s ? String(decoding: data[s..<pos], as: UTF8.self) : nil
    }

    mutating func matches(_ word: String) -> Bool {
        skipSpace()
        let bytes = Array(word.utf8)
        guard pos + bytes.count <= end, data[pos..<(pos + bytes.count)].elementsEqual(bytes) else { return false }
        pos += bytes.count
        return true
    }

    mutating func object(depth: Int = 0) throws -> PDFObject {
        // Real documents nest a handful of levels. 128 overflowed the 512 KB stack of a background thread under
        // Address Sanitizer, whose frames are larger, so the limit keeps a wide margin.
        guard depth < 64 else { throw SemnaError.pdfMalformed("nesting too deep") }
        skipSpace()
        guard pos < end else { throw SemnaError.pdfMalformed("unexpected end of data") }
        let c = data[pos]
        switch c {
        case UInt8(ascii: "/"):
            pos += 1
            let s = pos
            while pos < end, !Self.isSpace(data[pos]), !Self.isDelim(data[pos]) { pos += 1 }
            return .name(String(decoding: data[s..<pos], as: UTF8.self))
        case UInt8(ascii: "("):
            return .string(try literalString())
        case UInt8(ascii: "<"):
            if pos + 1 < end, data[pos + 1] == UInt8(ascii: "<") {
                pos += 2
                var dict = PDFDict()
                while true {
                    skipSpace()
                    guard pos < end else { throw SemnaError.pdfMalformed("unterminated dictionary") }
                    if data[pos] == UInt8(ascii: ">") {
                        // A lone ">" at the end of the data would otherwise move the lexer past its end.
                        guard pos + 1 < end, data[pos + 1] == UInt8(ascii: ">") else { throw SemnaError.pdfMalformed("unterminated dictionary") }
                        pos += 2
                        return .dict(dict)
                    }
                    guard case .name(let key) = try object(depth: depth + 1) else { throw SemnaError.pdfMalformed("dictionary key") }
                    dict.entries.append((key: key, value: try object(depth: depth + 1)))
                }
            }
            let s = pos
            while pos < end, data[pos] != UInt8(ascii: ">") { pos += 1 }
            guard pos < end else { throw SemnaError.pdfMalformed("unterminated hex string") }
            pos += 1
            return .string(Data(data[s..<pos]))
        case UInt8(ascii: "["):
            pos += 1
            var items: [PDFObject] = []
            while true {
                skipSpace()
                guard pos < end else { throw SemnaError.pdfMalformed("unterminated array") }
                if data[pos] == UInt8(ascii: "]") { pos += 1; return .array(items) }
                items.append(try object(depth: depth + 1))
            }
        default:
            let s = pos
            while pos < end, !Self.isSpace(data[pos]), !Self.isDelim(data[pos]) { pos += 1 }
            guard pos > s else { throw SemnaError.pdfMalformed("unexpected byte") }
            let word = String(decoding: data[s..<pos], as: UTF8.self)
            switch word {
            case "true": return .bool(true)
            case "false": return .bool(false)
            case "null": return .null
            default: break
            }
            guard Double(word) != nil else { throw SemnaError.pdfMalformed("unexpected token \(word.prefix(16))") }
            // Lookahead for "n g R".
            if let n = Int(word), n >= 0 {
                let save = pos
                skipSpace()
                let gs = pos
                while pos < end, data[pos] >= 48, data[pos] <= 57 { pos += 1 }
                if pos > gs, let g = Int(String(decoding: data[gs..<pos], as: UTF8.self)) {
                    skipSpace()
                    if pos < end, data[pos] == UInt8(ascii: "R"),
                       pos + 1 >= end || Self.isSpace(data[pos + 1]) || Self.isDelim(data[pos + 1]) {
                        pos += 1
                        return .ref(n, g)
                    }
                }
                pos = save
            }
            return .number(word)
        }
    }

    private mutating func literalString() throws -> Data {
        let s = pos
        var depth = 0
        while pos < end {
            let c = data[pos]
            if c == UInt8(ascii: "\\") { pos += 2; continue }
            if c == UInt8(ascii: "(") { depth += 1 }
            if c == UInt8(ascii: ")") {
                depth -= 1
                if depth == 0 { pos += 1; return Data(data[s..<pos]) }
            }
            pos += 1
        }
        throw SemnaError.pdfMalformed("unterminated string")
    }
}

enum Flate {
    /// Largest stream Semna inflates. Only cross reference and object streams are decoded, and real ones are small;
    /// without a cap a tiny "zip bomb" PDF could make Semna allocate gigabytes.
    static let maxInflated = 256 << 20

    /// Inflates a zlib stream (RFC 1950) using Apple's raw deflate decoder.
    static func inflate(_ input: Data, limit: Int = maxInflated) throws -> Data {
        guard input.count > 2 else { throw SemnaError.pdfMalformed("short flate stream") }
        return try process(input.dropFirst(2), operation: COMPRESSION_STREAM_DECODE, limit: limit)
    }

    /// Produces a zlib stream with header and Adler-32 trailer, as PDF requires.
    static func deflate(_ input: Data) throws -> Data {
        var out = Data([0x78, 0x9C])
        out.append(try process(input, operation: COMPRESSION_STREAM_ENCODE))
        var a: UInt32 = 1, b: UInt32 = 0
        for byte in input { a = (a + UInt32(byte)) % 65521; b = (b + a) % 65521 }
        let adler = (b << 16) | a
        out.append(contentsOf: [UInt8(adler >> 24), UInt8(adler >> 16 & 0xFF), UInt8(adler >> 8 & 0xFF), UInt8(adler & 0xFF)])
        return out
    }

    private static func process(_ input: Data, operation: compression_stream_operation, limit: Int = .max) throws -> Data {
        // Empty data has no base address, which the force unwrap below would trap on.
        guard !input.isEmpty else {
            if operation == COMPRESSION_STREAM_DECODE { throw SemnaError.pdfMalformed("short flate stream") }
            return Data([0x03, 0x00]) // A single empty, final deflate block.
        }
        var stream = compression_stream(dst_ptr: UnsafeMutablePointer<UInt8>.allocate(capacity: 1), dst_size: 0,
                                        src_ptr: UnsafePointer(UnsafeMutablePointer<UInt8>.allocate(capacity: 1)), src_size: 0, state: nil)
        guard compression_stream_init(&stream, operation, COMPRESSION_ZLIB) == COMPRESSION_STATUS_OK else {
            throw SemnaError.pdfMalformed("compression failed")
        }
        defer { compression_stream_destroy(&stream) }
        let chunk = 64 * 1024
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: chunk)
        defer { buffer.deallocate() }
        var output = Data()
        try input.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            stream.src_ptr = raw.bindMemory(to: UInt8.self).baseAddress!
            stream.src_size = raw.count
            stream.dst_ptr = buffer
            stream.dst_size = chunk
            while true {
                let flags = operation == COMPRESSION_STREAM_ENCODE ? Int32(COMPRESSION_STREAM_FINALIZE.rawValue) : 0
                let status = compression_stream_process(&stream, flags)
                switch status {
                case COMPRESSION_STATUS_OK:
                    if stream.dst_size == 0 {
                        guard output.count <= limit - chunk else { throw SemnaError.pdfMalformed("compressed stream is too large") }
                        output.append(buffer, count: chunk)
                        stream.dst_ptr = buffer
                        stream.dst_size = chunk
                    } else if stream.src_size == 0 && operation == COMPRESSION_STREAM_DECODE {
                        // Truncated input: keep what we have.
                        output.append(buffer, count: chunk - stream.dst_size)
                        return
                    }
                case COMPRESSION_STATUS_END:
                    output.append(buffer, count: chunk - stream.dst_size)
                    return
                default:
                    throw SemnaError.pdfMalformed("corrupt compressed data")
                }
            }
        }
        return output
    }

    /// Reverses PNG row predictors used by cross reference and object streams.
    static func unpredict(_ data: Data, predictor: Int, columns: Int, colors: Int = 1, bits: Int = 8) throws -> Data {
        guard predictor >= 10 else { return data }
        // The sizes come from the file. Bounded first, so the arithmetic below cannot overflow and trap.
        guard (1...(1 << 24)).contains(columns), (1...64).contains(colors), [1, 2, 4, 8, 16].contains(bits) else {
            throw SemnaError.pdfMalformed("bad predictor parameters")
        }
        let bpp = max(1, colors * bits / 8)
        let rowBytes = (columns * colors * bits + 7) / 8
        let stride = rowBytes + 1
        let input = [UInt8](data)
        guard rowBytes > 0, input.count % stride == 0 else { throw SemnaError.pdfMalformed("bad predictor data") }
        var out = [UInt8](repeating: 0, count: input.count / stride * rowBytes)
        var prev = [UInt8](repeating: 0, count: rowBytes)
        for row in 0..<(input.count / stride) {
            let type = input[row * stride]
            var cur = Array(input[(row * stride + 1)..<(row * stride + stride)])
            for i in 0..<rowBytes {
                let a = i >= bpp ? Int(cur[i - bpp]) : 0
                let b = Int(prev[i])
                let c = i >= bpp ? Int(prev[i - bpp]) : 0
                var add = 0
                switch type {
                case 0: add = 0
                case 1: add = a
                case 2: add = b
                case 3: add = (a + b) / 2
                case 4:
                    let p = a + b - c
                    let pa = abs(p - a), pb = abs(p - b), pc = abs(p - c)
                    add = (pa <= pb && pa <= pc) ? a : (pb <= pc ? b : c)
                default: throw SemnaError.pdfMalformed("bad predictor")
                }
                cur[i] = UInt8((Int(cur[i]) + add) & 0xFF)
            }
            out.replaceSubrange((row * rowBytes)..<((row + 1) * rowBytes), with: cur)
            prev = cur
        }
        return Data(out)
    }
}

/// Reads the structure of a PDF: cross references, trailer, objects, page tree.
public final class PDFFile {
    public let data: Data
    enum Entry { case offset(Int, Int); case compressed(Int, Int); case free }
    private(set) var entries: [Int: Entry] = [:]
    private(set) var trailer = PDFDict()
    private(set) var startXRef = 0
    private(set) var usesXRefStream = false
    private var objectStreams: [Int: [Int: PDFObject]] = [:]
    /// Object streams being read right now. A stream whose /Length points at an object stored inside itself (or a
    /// cycle of such streams) would otherwise recurse until the stack overflows.
    private var loadingStreams = Set<Int>()
    /// Page and field trees deeper than this are refused. Real trees are a few levels deep, and walking a hostile
    /// chain of thousands of nested nodes recursively would overflow a background thread's stack.
    static let maxTreeDepth = 256

    public init(data: Data) throws {
        self.data = data
        guard data.prefix(1024).range(of: Data("%PDF-".utf8)) != nil else { throw SemnaError.pdfMalformed("not a PDF") }
        guard let sx = Self.findStartXRef(data) else { throw SemnaError.pdfMalformed("no startxref") }
        startXRef = sx
        var visited = Set<Int>()
        var next: Int? = sx
        var first = true
        var pendingXRefStm: [Int] = []
        while let offset = next ?? pendingXRefStm.popLast() {
            guard visited.insert(offset).inserted else { next = nil; if pendingXRefStm.isEmpty { break }; continue }
            let (t, isStream) = try readXRefSection(at: offset)
            if first { trailer = t; usesXRefStream = isStream; first = false }
            if let stm = t["XRefStm"]?.intValue { pendingXRefStm.append(stm) }
            next = t["Prev"]?.intValue
            if next == nil, pendingXRefStm.isEmpty { break }
        }
        guard trailer["Root"] != nil else { throw SemnaError.pdfMalformed("no document catalog") }
        if trailer["Encrypt"] != nil { throw SemnaError.pdfEncrypted }
    }

    /// The first unused object number. A /Size smaller than an object in use (some producers write one) is not
    /// trusted, or the objects added while signing would take the numbers of existing ones and corrupt the document.
    public var size: Int {
        let used = entries.compactMap { number, entry -> Int? in
            if case .free = entry { return nil }
            return number
        }.max().map { $0 + 1 } ?? 1
        return max(trailer["Size"]?.intValue ?? 0, used)
    }

    private static func findStartXRef(_ data: Data) -> Int? {
        let window = data.suffix(4096)
        guard let r = window.range(of: Data("startxref".utf8), options: .backwards) else { return nil }
        var lex = PDFLexer(data, at: r.upperBound - data.startIndex)
        return lex.keyword().flatMap { Int($0) }
    }

    private func readXRefSection(at offset: Int) throws -> (PDFDict, Bool) {
        guard offset >= 0, offset < data.count else { throw SemnaError.pdfMalformed("bad xref offset") }
        var lex = PDFLexer(data, at: offset)
        if lex.matches("xref") {
            while true {
                lex.skipSpace()
                if lex.matches("trailer") { break }
                // A negative count would trap in the range below, and a huge first number would overflow a + i.
                guard let a = lex.keyword().flatMap({ Int($0) }), let n = lex.keyword().flatMap({ Int($0) }),
                      a >= 0, n >= 0, a <= Int.max - n else {
                    throw SemnaError.pdfMalformed("bad xref table")
                }
                for i in 0..<n {
                    guard let off = lex.keyword().flatMap({ Int($0) }), let gen = lex.keyword().flatMap({ Int($0) }), let kind = lex.keyword() else {
                        throw SemnaError.pdfMalformed("bad xref entry")
                    }
                    let num = a + i
                    if entries[num] == nil { entries[num] = kind == "n" ? .offset(off, gen) : .free }
                }
            }
            guard case .dict(let t) = try lex.object() else { throw SemnaError.pdfMalformed("bad trailer") }
            return (t, false)
        }
        // Cross reference stream.
        let (dict, body) = try readIndirectStream(at: offset)
        // Each width is a byte count: a negative one would trap in the field reader, and more than 8 cannot fit an Int.
        guard dict["Type"]?.nameValue == "XRef", let w = dict["W"]?.arrayValue?.compactMap(\.intValue), w.count == 3,
              w.allSatisfy({ (0...8).contains($0) }) else {
            throw SemnaError.pdfMalformed("bad xref stream")
        }
        let bytes = [UInt8](try decode(body, dict: dict))
        let width = w.reduce(0, +)
        guard width > 0 else { throw SemnaError.pdfMalformed("bad xref widths") }
        let index = dict["Index"]?.arrayValue?.compactMap(\.intValue) ?? [0, dict["Size"]?.intValue ?? 0]
        var p = 0
        var pair = 0
        while pair + 1 < index.count {
            guard index[pair] >= 0, index[pair + 1] >= 0, index[pair] <= Int.max - index[pair + 1] else {
                throw SemnaError.pdfMalformed("bad xref stream index")
            }
            for i in 0..<index[pair + 1] {
                guard p + width <= bytes.count else { break }
                func field(_ at: Int, _ len: Int, _ def: Int) -> Int {
                    if len == 0 { return def }
                    var v = 0
                    for k in 0..<len { v = v << 8 | Int(bytes[at + k]) }
                    return v
                }
                let type = field(p, w[0], 1)
                let f2 = field(p + w[0], w[1], 0)
                let f3 = field(p + w[0] + w[1], w[2], 0)
                let num = index[pair] + i
                if entries[num] == nil {
                    switch type {
                    case 1: entries[num] = .offset(f2, f3)
                    case 2: entries[num] = .compressed(f2, f3)
                    default: entries[num] = .free
                    }
                }
                p += width
            }
            pair += 2
        }
        return (dict, true)
    }

    private func readIndirectStream(at offset: Int) throws -> (PDFDict, Data) {
        var lex = PDFLexer(data, at: offset)
        guard lex.keyword() != nil, lex.keyword() != nil, lex.matches("obj") else { throw SemnaError.pdfMalformed("bad object header") }
        guard case .dict(let d) = try lex.object() else { throw SemnaError.pdfMalformed("expected stream") }
        guard lex.matches("stream") else { throw SemnaError.pdfMalformed("expected stream") }
        var start = lex.pos
        if start < data.endIndex, data[start] == 13 { start += 1 }
        if start < data.endIndex, data[start] == 10 { start += 1 }
        var length = d["Length"]?.intValue
        if let (n, _) = d["Length"]?.refValue, let l = try? object(n)?.intValue { length = l }
        // Compared without computing start + length, which a huge /Length would overflow. A negative one is ignored.
        if let length, length >= 0, length <= data.endIndex - start {
            var check = PDFLexer(data, at: start + length - data.startIndex)
            if check.matches("endstream") { return (d, Data(data[start..<(start + length)])) }
        }
        guard let r = data.range(of: Data("endstream".utf8), in: start..<data.endIndex) else {
            throw SemnaError.pdfMalformed("unterminated stream")
        }
        return (d, Data(data[start..<r.lowerBound]))
    }

    private func decode(_ body: Data, dict: PDFDict) throws -> Data {
        var filters: [String] = []
        if let f = dict["Filter"]?.nameValue { filters = [f] }
        if let f = dict["Filter"]?.arrayValue { filters = f.compactMap(\.nameValue) }
        guard filters.allSatisfy({ $0 == "FlateDecode" || $0 == "Fl" }) else {
            throw SemnaError.pdfMalformed("unsupported stream filter")
        }
        guard !filters.isEmpty else { return body }
        var out = try Flate.inflate(body)
        var parms = dict["DecodeParms"]?.dictValue
        if parms == nil, let first = dict["DecodeParms"]?.arrayValue?.first?.dictValue { parms = first }
        if let parms, let predictor = parms["Predictor"]?.intValue, predictor >= 10 {
            out = try Flate.unpredict(out, predictor: predictor, columns: parms["Columns"]?.intValue ?? 1,
                                      colors: parms["Colors"]?.intValue ?? 1, bits: parms["BitsPerComponent"]?.intValue ?? 8)
        }
        return out
    }

    /// Fetches an indirect object's value. Streams return their dictionary only.
    public func object(_ number: Int) throws -> PDFObject? {
        guard let entry = entries[number] else { return nil }
        switch entry {
        case .free: return nil
        case .offset(let off, _):
            var lex = PDFLexer(data, at: off)
            guard let a = lex.keyword(), Int(a) == number, lex.keyword() != nil, lex.matches("obj") else {
                throw SemnaError.pdfMalformed("object \(number) is not at its recorded offset")
            }
            return try lex.object()
        case .compressed(let stm, _):
            if objectStreams[stm] == nil {
                guard loadingStreams.insert(stm).inserted else { throw SemnaError.pdfMalformed("object stream \(stm) refers to itself") }
                defer { loadingStreams.remove(stm) }
                objectStreams[stm] = try loadObjectStream(stm)
            }
            return objectStreams[stm]?[number]
        }
    }

    private func loadObjectStream(_ number: Int) throws -> [Int: PDFObject] {
        guard case .offset(let off, _)? = entries[number] else { throw SemnaError.pdfMalformed("bad object stream") }
        let (dict, body) = try readIndirectStream(at: off)
        // A negative count would trap in the loop below. Offsets are checked so first + rel cannot overflow.
        guard let n = dict["N"]?.intValue, let first = dict["First"]?.intValue, n >= 0, first >= 0 else { throw SemnaError.pdfMalformed("bad object stream") }
        let content = try decode(body, dict: dict)
        var header = PDFLexer(content)
        var pairs: [(Int, Int)] = []
        for _ in 0..<n {
            guard let a = header.keyword().flatMap({ Int($0) }), let b = header.keyword().flatMap({ Int($0) }), b >= 0, b <= Int.max - first else {
                throw SemnaError.pdfMalformed("bad object stream header")
            }
            pairs.append((a, b))
        }
        var out: [Int: PDFObject] = [:]
        for (num, rel) in pairs {
            var lex = PDFLexer(content, at: first + rel)
            out[num] = try lex.object()
        }
        return out
    }

    /// The decoded contents of a stream object.
    public func streamData(_ o: PDFObject) throws -> Data? {
        guard let (n, _) = o.refValue, case .offset(let off, _)? = entries[n] else { return nil }
        let (dict, body) = try readIndirectStream(at: off)
        return try decode(body, dict: dict)
    }

    public func resolve(_ o: PDFObject?) throws -> PDFObject? {
        var cur = o
        var hops = 0
        while case .ref(let n, _)? = cur {
            cur = try object(n)
            hops += 1
            if hops > 32 { throw SemnaError.pdfMalformed("reference loop") }
        }
        return cur
    }

    public func catalog() throws -> (ref: Int, dict: PDFDict) {
        guard let (n, _) = trailer["Root"]?.refValue, let d = try object(n)?.dictValue else {
            throw SemnaError.pdfMalformed("no document catalog")
        }
        return (n, d)
    }

    public struct Page {
        public let objectNumber: Int
        public let dict: PDFDict
        public let mediaBox: [Double]
    }

    /// Walks the page tree to a 0-based page, carrying inherited attributes.
    public func page(at index: Int) throws -> Page {
        guard let pagesRef = try catalog().dict["Pages"]?.refValue else { throw SemnaError.pdfMalformed("no page tree") }
        var remaining = index
        var visited = Set<Int>()
        func walk(_ n: Int, inherited: [Double]?, depth: Int = 0) throws -> Page? {
            guard depth < Self.maxTreeDepth else { throw SemnaError.pdfMalformed("page tree too deep") }
            guard visited.insert(n).inserted, let d = try object(n)?.dictValue else { return nil }
            let box = try resolve(d["MediaBox"])?.arrayValue?.compactMap { try? resolve($0)?.doubleValue } ?? inherited
            if let kids = try resolve(d["Kids"])?.arrayValue {
                for k in kids {
                    guard let (kn, _) = k.refValue else { continue }
                    if let p = try walk(kn, inherited: box, depth: depth + 1) { return p }
                }
                return nil
            }
            if remaining == 0 { return Page(objectNumber: n, dict: d, mediaBox: box ?? [0, 0, 612, 792]) }
            remaining -= 1
            return nil
        }
        guard let p = try walk(pagesRef.0, inherited: nil) else { throw SemnaError.pdfMalformed("page \(index + 1) not found") }
        return p
    }

    /// Signature fields found in the AcroForm, in document order.
    public func signatureFields() throws -> [PDFDict] {
        guard let form = try resolve(try catalog().dict["AcroForm"])?.dictValue,
              let fields = try resolve(form["Fields"])?.arrayValue else { return [] }
        var out: [PDFDict] = []
        var visited = Set<Int>()
        func walk(_ o: PDFObject, inheritedFT: String?, depth: Int = 0) throws {
            guard depth < Self.maxTreeDepth else { throw SemnaError.pdfMalformed("form field tree too deep") }
            if let (n, _) = o.refValue, !visited.insert(n).inserted { return }
            guard let d = try resolve(o)?.dictValue else { return }
            let ft = d["FT"]?.nameValue ?? inheritedFT
            if ft == "Sig", d["V"] != nil { out.append(d) }
            if let kids = try resolve(d["Kids"])?.arrayValue {
                for k in kids { try walk(k, inheritedFT: ft, depth: depth + 1) }
            }
        }
        for f in fields { try walk(f, inheritedFT: nil) }
        return out
    }
}
