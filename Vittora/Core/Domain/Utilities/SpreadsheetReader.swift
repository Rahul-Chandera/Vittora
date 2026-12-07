import Compression
import Foundation

/// Reads the spreadsheets banks hand out as "Excel" statement downloads into the same
/// rows of cell text the CSV import reads: real `.xlsx` workbooks (a zip of XML), and the
/// `.xls` files that are really an HTML table. Excel 97 binary `.xls` files are read by
/// `LegacyExcelReader`.
enum SpreadsheetReader {

    nonisolated static func isXLSX(_ data: Data) -> Bool {
        data.starts(with: [0x50, 0x4B, 0x03, 0x04])
    }

    /// Excel 97–2003 binary workbooks (OLE compound files).
    nonisolated static func isLegacyExcel(_ data: Data) -> Bool {
        data.starts(with: [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1])
    }

    // MARK: - XLSX

    /// The first worksheet's rows. Numbers come back as Excel wrote them ("1234.5"), and
    /// dates usually as Excel's day count ("46113"), which the date parser accepts.
    nonisolated static func xlsxRows(from data: Data) -> [[String]]? {
        let bytes = [UInt8](data)
        guard let entries = ZipReader.entries(in: bytes) else { return nil }
        // ponytail: sheet1 or the lowest-numbered sheet; bank exports have one sheet.
        let sheetName = entries["xl/worksheets/sheet1.xml"] != nil
            ? "xl/worksheets/sheet1.xml"
            : entries.keys.filter { $0.hasPrefix("xl/worksheets/sheet") && $0.hasSuffix(".xml") }.sorted().first
        guard let sheetName, let sheetEntry = entries[sheetName],
              let sheetXML = ZipReader.extract(sheetEntry, from: bytes)
        else { return nil }

        var sharedStrings: [String] = []
        if let entry = entries["xl/sharedStrings.xml"], let xml = ZipReader.extract(entry, from: bytes) {
            let handler = SharedStringsHandler()
            let parser = XMLParser(data: xml)
            parser.delegate = handler
            guard parser.parse() else { return nil }
            sharedStrings = handler.strings
        }

        let handler = SheetHandler(sharedStrings: sharedStrings)
        let parser = XMLParser(data: sheetXML)
        parser.delegate = handler
        guard parser.parse() else { return nil }
        return handler.rows
    }

    // MARK: - HTML table

    /// Several banks' "Excel" download is an HTML page with a `.xls` name. Each `<tr>` is
    /// a row and each `<td>`/`<th>` a cell, tags inside a cell dropped.
    nonisolated static func htmlTableRows(from html: String) -> [[String]] {
        let rowPattern = try? NSRegularExpression(pattern: #"<tr\b[^>]*>(.*?)</tr\s*>"#, options: [.caseInsensitive, .dotMatchesLineSeparators])
        let cellPattern = try? NSRegularExpression(pattern: #"<t[dh]\b[^>]*>(.*?)</t[dh]\s*>"#, options: [.caseInsensitive, .dotMatchesLineSeparators])
        guard let rowPattern, let cellPattern else { return [] }
        let source = html as NSString
        var rows: [[String]] = []
        for rowMatch in rowPattern.matches(in: html, range: NSRange(location: 0, length: source.length)) {
            let rowHTML = source.substring(with: rowMatch.range(at: 1))
            let rowSource = rowHTML as NSString
            let cells = cellPattern.matches(in: rowHTML, range: NSRange(location: 0, length: rowSource.length)).map {
                cellText(rowSource.substring(with: $0.range(at: 1)))
            }
            if !cells.allSatisfy(\.isEmpty) { rows.append(cells) }
        }
        return rows
    }

    nonisolated private static func cellText(_ html: String) -> String {
        var text = html.replacingOccurrences(of: #"<br\s*/?>"#, with: " ", options: [.regularExpression, .caseInsensitive])
        text = text.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
        for (entity, value) in [("&nbsp;", " "), ("&#160;", " "), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&amp;", "&")] {
            text = text.replacingOccurrences(of: entity, with: value, options: .caseInsensitive)
        }
        return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

// MARK: - Zip

/// Just enough of the zip format for an .xlsx: the central directory, and entries that
/// are stored or deflated. No zip64, no encryption.
private nonisolated enum ZipReader {
    struct Entry {
        let method: Int
        let compressedSize: Int
        let size: Int
        let localHeaderOffset: Int
    }

    /// Larger than any statement; refuses a zip bomb rather than allocating for it.
    static let maxEntrySize = 64 * 1024 * 1024

    nonisolated static func entries(in bytes: [UInt8]) -> [String: Entry]? {
        guard bytes.count >= 22 else { return nil }
        // The end-of-central-directory record is last, followed by a comment of up to 64 KB.
        var eocd: Int?
        var position = bytes.count - 22
        let floor = max(0, bytes.count - 22 - 65_535)
        while position >= floor {
            if u32(bytes, position) == 0x0605_4B50 { eocd = position; break }
            position -= 1
        }
        guard let eocd, let count = u16(bytes, eocd + 10), var cursor = u32(bytes, eocd + 16) else { return nil }

        var result: [String: Entry] = [:]
        for _ in 0..<count {
            guard u32(bytes, cursor) == 0x0201_4B50,
                  let method = u16(bytes, cursor + 10),
                  let compressedSize = u32(bytes, cursor + 20),
                  let size = u32(bytes, cursor + 24),
                  let nameLength = u16(bytes, cursor + 28),
                  let extraLength = u16(bytes, cursor + 30),
                  let commentLength = u16(bytes, cursor + 32),
                  let localOffset = u32(bytes, cursor + 42),
                  cursor + 46 + nameLength <= bytes.count
            else { return nil }
            let name = String(decoding: bytes[(cursor + 46)..<(cursor + 46 + nameLength)], as: UTF8.self)
            result[name] = Entry(method: method, compressedSize: compressedSize, size: size, localHeaderOffset: localOffset)
            cursor += 46 + nameLength + extraLength + commentLength
        }
        return result
    }

    nonisolated static func extract(_ entry: Entry, from bytes: [UInt8]) -> Data? {
        let header = entry.localHeaderOffset
        guard u32(bytes, header) == 0x0403_4B50,
              let nameLength = u16(bytes, header + 26),
              let extraLength = u16(bytes, header + 28),
              entry.size <= maxEntrySize
        else { return nil }
        let start = header + 30 + nameLength + extraLength
        guard start + entry.compressedSize <= bytes.count else { return nil }
        let compressed = bytes[start..<(start + entry.compressedSize)]

        switch entry.method {
        case 0:
            return Data(compressed)
        case 8:
            guard entry.size > 0 else { return Data() }
            var output = [UInt8](repeating: 0, count: entry.size)
            // COMPRESSION_ZLIB is raw DEFLATE (RFC 1951), which is what zip stores.
            let written = compressed.withUnsafeBufferPointer { source in
                output.withUnsafeMutableBufferPointer { destination in
                    guard let sourceBase = source.baseAddress, let destinationBase = destination.baseAddress else { return 0 }
                    return compression_decode_buffer(
                        destinationBase, entry.size,
                        sourceBase, source.count,
                        nil, COMPRESSION_ZLIB
                    )
                }
            }
            return written == entry.size ? Data(output) : nil
        default:
            return nil
        }
    }

    nonisolated private static func u16(_ bytes: [UInt8], _ offset: Int) -> Int? {
        unsigned(bytes, offset, count: 2)
    }

    nonisolated private static func u32(_ bytes: [UInt8], _ offset: Int) -> Int? {
        unsigned(bytes, offset, count: 4)
    }

    /// Little-endian, least significant byte first. A loop: Xcode 26's type checker
    /// gives up on the four-term shift-and-or expression.
    nonisolated private static func unsigned(_ bytes: [UInt8], _ offset: Int, count: Int) -> Int? {
        guard offset >= 0, offset + count <= bytes.count else { return nil }
        var value = 0
        for index in stride(from: count - 1, through: 0, by: -1) {
            value = value << 8 | Int(bytes[offset + index])
        }
        return value
    }
}

// MARK: - XML handlers

/// `xl/sharedStrings.xml`: one `<si>` per string, its text in one or more `<t>` runs.
private nonisolated final class SharedStringsHandler: NSObject, XMLParserDelegate {
    var strings: [String] = []
    private var current = ""
    private var inText = false
    private var phoneticDepth = 0

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        switch name {
        case "si": current = ""
        case "rPh": phoneticDepth += 1   // reading hints for East Asian text, not cell text
        case "t": inText = phoneticDepth == 0
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inText { current += string }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        switch name {
        case "si": strings.append(current)
        case "rPh": phoneticDepth -= 1
        case "t": inText = false
        default: break
        }
    }
}

/// A worksheet: `<row>` of `<c r="B3" t="s"><v>4</v></c>`. Cells may skip columns, so
/// each lands at the column its reference names.
private nonisolated final class SheetHandler: NSObject, XMLParserDelegate {
    var rows: [[String]] = []
    private let sharedStrings: [String]
    private var row: [String] = []
    private var cellColumn = 0
    private var cellType: String?
    private var cellValue = ""
    private var inValue = false

    init(sharedStrings: [String]) {
        self.sharedStrings = sharedStrings
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        switch name {
        case "row":
            row = []
        case "c":
            cellColumn = attributes["r"].flatMap(Self.columnIndex) ?? row.count
            cellType = attributes["t"]
            cellValue = ""
        case "v", "t":
            inValue = true
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inValue { cellValue += string }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        switch name {
        case "v", "t":
            inValue = false
        case "c":
            var text = cellValue
            if cellType == "s" {
                text = Int(cellValue).flatMap { sharedStrings.indices.contains($0) ? sharedStrings[$0] : nil } ?? ""
            }
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if cellColumn >= row.count {
                row += Array(repeating: "", count: cellColumn - row.count + 1)
            }
            row[cellColumn] = text
        case "row":
            if !row.allSatisfy(\.isEmpty) { rows.append(row) }
        default:
            break
        }
    }

    /// "B3" → 1, "AA10" → 26.
    static func columnIndex(_ reference: String) -> Int? {
        var index = 0
        var sawLetter = false
        for scalar in reference.unicodeScalars {
            guard (65...90).contains(scalar.value) else { break }
            index = index * 26 + Int(scalar.value - 64)
            sawLetter = true
        }
        return sawLetter ? index - 1 : nil
    }
}
