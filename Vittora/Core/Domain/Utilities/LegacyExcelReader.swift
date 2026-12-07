import Foundation

/// Reads the first worksheet of an Excel 97–2003 binary workbook (`.xls`, BIFF8) into
/// rows of cell text, the way `SpreadsheetReader` reads an `.xlsx`.
///
/// Two layers: the OLE compound file that holds the "Workbook" stream, and the BIFF
/// records in it. Only what a statement needs is read: shared strings, text, number
/// and formula-result cells. Encrypted workbooks and BIFF5 (Excel 95) return nil.
enum LegacyExcelReader {

    nonisolated static func rows(from data: Data) -> [[String]]? {
        let bytes = [UInt8](data)
        guard let file = CompoundFile(bytes: bytes),
              let workbook = file.stream(named: "Workbook")
        else { return nil }
        return BIFFSheet.firstWorksheetRows(workbook)
    }
}

// MARK: - Compound file

/// The OLE / Compound File Binary container: a FAT of sector chains, a directory of
/// named streams, and a mini stream for streams under the cutoff size.
private nonisolated struct CompoundFile {
    private let bytes: [UInt8]
    private let sectorSize: Int
    private let miniSectorSize: Int
    private let miniStreamCutoff: Int
    private let fat: [UInt32]
    private let directory: [(name: String, type: UInt8, start: UInt32, size: Int)]

    private static let endOfChain: UInt32 = 0xFFFF_FFFE
    private static let freeSector: UInt32 = 0xFFFF_FFFF

    init?(bytes: [UInt8]) {
        guard bytes.count >= 512,
              bytes.starts(with: [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]),
              let sectorShift = Self.u16(bytes, 0x1E), (9...12).contains(sectorShift),
              let miniShift = Self.u16(bytes, 0x20), miniShift < sectorShift,
              let fatSectorCount = Self.u32(bytes, 0x2C),
              let firstDirectorySector = Self.u32(bytes, 0x30),
              let cutoff = Self.u32(bytes, 0x38),
              let firstDIFATSector = Self.u32(bytes, 0x44)
        else { return nil }
        self.bytes = bytes
        sectorSize = 1 << sectorShift
        miniSectorSize = 1 << miniShift
        miniStreamCutoff = Int(cutoff)

        // The FAT's own sectors: 109 listed in the header, the rest in DIFAT sectors.
        var fatSectors: [UInt32] = (0..<109).compactMap { Self.u32(bytes, 0x4C + $0 * 4) }
        var difat = firstDIFATSector
        var guardCount = 0
        let perDIFAT = sectorSize / 4 - 1
        while difat < 0xFFFF_FFFA, guardCount < 10_000 {
            let base = (Int(difat) + 1) * sectorSize
            fatSectors += (0..<perDIFAT).compactMap { Self.u32(bytes, base + $0 * 4) }
            guard let next = Self.u32(bytes, base + perDIFAT * 4) else { return nil }
            difat = next
            guardCount += 1
        }
        let fatSectorList = fatSectors.prefix(Int(fatSectorCount)).filter { $0 < 0xFFFF_FFFA }
        var fat: [UInt32] = []
        for sector in fatSectorList {
            let base = (Int(sector) + 1) * sectorSize
            fat += (0..<(sectorSize / 4)).compactMap { Self.u32(bytes, base + $0 * 4) }
        }
        self.fat = fat

        // Directory: 128-byte entries along the directory sector chain.
        let directoryBytes = Self.chainData(bytes: bytes, fat: fat, start: firstDirectorySector, sectorSize: sectorSize)
        var directory: [(name: String, type: UInt8, start: UInt32, size: Int)] = []
        var offset = 0
        while offset + 128 <= directoryBytes.count {
            let nameLength = Int(directoryBytes[offset + 0x40]) | Int(directoryBytes[offset + 0x41]) << 8
            let type = directoryBytes[offset + 0x42]
            let units = max(0, min(32, nameLength / 2) - 1)   // length includes the terminating NUL
            let name = String(decoding: (0..<units).map {
                UInt16(directoryBytes[offset + $0 * 2]) | UInt16(directoryBytes[offset + $0 * 2 + 1]) << 8
            }, as: UTF16.self)
            let start = UInt32(directoryBytes[offset + 0x74]) | UInt32(directoryBytes[offset + 0x75]) << 8
                | UInt32(directoryBytes[offset + 0x76]) << 16 | UInt32(directoryBytes[offset + 0x77]) << 24
            let size = Int(directoryBytes[offset + 0x78]) | Int(directoryBytes[offset + 0x79]) << 8
                | Int(directoryBytes[offset + 0x7A]) << 16 | Int(directoryBytes[offset + 0x7B]) << 24
            directory.append((name, type, start, size))
            offset += 128
        }
        self.directory = directory
        self.firstMiniFATSector = Self.u32(bytes, 0x3C) ?? Self.endOfChain
    }

    private let firstMiniFATSector: UInt32

    func stream(named name: String) -> [UInt8]? {
        guard let entry = directory.first(where: { $0.type == 2 && $0.name == name }),
              entry.size <= 64 * 1024 * 1024
        else { return nil }
        if entry.size >= miniStreamCutoff {
            let data = Self.chainData(bytes: bytes, fat: fat, start: entry.start, sectorSize: sectorSize)
            return data.count >= entry.size ? Array(data.prefix(entry.size)) : nil
        }
        // Small streams live in the mini stream, which is the root entry's data,
        // addressed in mini sectors through the mini FAT.
        guard let root = directory.first(where: { $0.type == 5 }) else { return nil }
        let miniStream = Self.chainData(bytes: bytes, fat: fat, start: root.start, sectorSize: sectorSize)
        let miniFATBytes = Self.chainData(bytes: bytes, fat: fat, start: firstMiniFATSector, sectorSize: sectorSize)
        let miniFAT: [UInt32] = stride(from: 0, to: miniFATBytes.count - 3, by: 4).map {
            UInt32(miniFATBytes[$0]) | UInt32(miniFATBytes[$0 + 1]) << 8 | UInt32(miniFATBytes[$0 + 2]) << 16 | UInt32(miniFATBytes[$0 + 3]) << 24
        }
        var result: [UInt8] = []
        var sector = entry.start
        var visited = 0
        while sector < 0xFFFF_FFFA, result.count < entry.size, visited <= miniFAT.count {
            let start = Int(sector) * miniSectorSize
            guard start + miniSectorSize <= miniStream.count, Int(sector) < miniFAT.count else { return nil }
            result += miniStream[start..<(start + miniSectorSize)]
            sector = miniFAT[Int(sector)]
            visited += 1
        }
        return result.count >= entry.size ? Array(result.prefix(entry.size)) : nil
    }

    private static func chainData(bytes: [UInt8], fat: [UInt32], start: UInt32, sectorSize: Int) -> [UInt8] {
        var data: [UInt8] = []
        var sector = start
        var visited = 0
        // A chain longer than the FAT is a loop in a damaged file.
        while sector < 0xFFFF_FFFA, visited <= fat.count {
            let base = (Int(sector) + 1) * sectorSize
            guard base + sectorSize <= bytes.count, Int(sector) < fat.count else { break }
            data += bytes[base..<(base + sectorSize)]
            sector = fat[Int(sector)]
            visited += 1
        }
        return data
    }

    private static func u16(_ bytes: [UInt8], _ offset: Int) -> Int? {
        guard offset >= 0, offset + 2 <= bytes.count else { return nil }
        return Int(bytes[offset]) | Int(bytes[offset + 1]) << 8
    }

    private static func u32(_ bytes: [UInt8], _ offset: Int) -> UInt32? {
        guard offset >= 0, offset + 4 <= bytes.count else { return nil }
        return UInt32(bytes[offset]) | UInt32(bytes[offset + 1]) << 8 | UInt32(bytes[offset + 2]) << 16 | UInt32(bytes[offset + 3]) << 24
    }
}

// MARK: - BIFF8

private nonisolated enum BIFFSheet {
    static func firstWorksheetRows(_ stream: [UInt8]) -> [[String]]? {
        var sharedStrings: [String] = []
        var cells: [Int: [Int: String]] = [:]
        enum Place { case start, globals, between, worksheet, otherSheet }
        var place = Place.start
        var pendingFormulaCell: (row: Int, column: Int)?
        var offset = 0

        func put(_ row: Int, _ column: Int, _ text: String) {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            cells[row, default: [:]][column] = trimmed
        }

        while offset + 4 <= stream.count {
            let type = u16(stream, offset)
            let length = u16(stream, offset + 2)
            let start = offset + 4
            guard start + length <= stream.count else { break }
            let record = Array(stream[start..<(start + length)])
            offset = start + length

            switch type {
            case 0x0809:   // BOF
                guard record.count >= 4 else { return nil }
                let version = u16(record, 0)
                guard version == 0x0600 else { return nil }   // BIFF8 only
                let kind = u16(record, 2)
                // The workbook globals come first; the first worksheet after them is
                // the one read. Chart and macro sheets are skipped.
                place = place == .start ? .globals : (kind == 0x0010 ? .worksheet : .otherSheet)
            case 0x002F:   // FILEPASS: encrypted
                return nil
            case 0x00FC where place == .globals:   // SST, maybe spread over CONTINUE records
                var segments = [record]
                while offset + 4 <= stream.count, u16(stream, offset) == 0x003C {
                    let continueLength = u16(stream, offset + 2)
                    guard offset + 4 + continueLength <= stream.count else { break }
                    segments.append(Array(stream[(offset + 4)..<(offset + 4 + continueLength)]))
                    offset += 4 + continueLength
                }
                sharedStrings = parseSST(segments)
            case 0x000A:   // EOF
                if place == .worksheet { return rows(from: cells) }
                place = .between
            default:
                guard place == .worksheet, record.count >= 6 else { break }
                let row = u16(record, 0)
                let column = u16(record, 2)
                switch type {
                case 0x00FD where record.count >= 10:   // LABELSST
                    let index = Int(u32(record, 6))
                    if sharedStrings.indices.contains(index) { put(row, column, sharedStrings[index]) }
                case 0x0204:   // LABEL
                    var reader = SegmentReader([Array(record.dropFirst(6))])
                    if let text = reader.unicodeString(lengthBytes: 2) { put(row, column, text) }
                case 0x0203 where record.count >= 14:   // NUMBER
                    put(row, column, format(double(record, 6)))
                case 0x027E where record.count >= 10:   // RK
                    put(row, column, format(rk(u32(record, 6))))
                case 0x00BD:   // MULRK: (xf, rk) pairs from column to the last column
                    let count = (record.count - 6) / 6
                    for index in 0..<count {
                        put(row, column + index, format(rk(u32(record, 4 + index * 6 + 2))))
                    }
                case 0x0006 where record.count >= 14:   // FORMULA: its cached result
                    if record[12] == 0xFF, record[13] == 0xFF {
                        if record[6] == 0 { pendingFormulaCell = (row, column) }   // text follows in STRING
                    } else {
                        put(row, column, format(double(record, 6)))
                    }
                case 0x0207:   // STRING: the text result of the formula before it
                    if let cell = pendingFormulaCell {
                        var reader = SegmentReader([record])
                        if let text = reader.unicodeString(lengthBytes: 2) { put(cell.row, cell.column, text) }
                        pendingFormulaCell = nil
                    }
                default:
                    break
                }
            }
        }
        return place == .worksheet ? rows(from: cells) : nil
    }

    private static func rows(from cells: [Int: [Int: String]]) -> [[String]] {
        cells.keys.sorted().compactMap { row in
            guard let columns = cells[row], let last = columns.keys.max() else { return nil }
            return (0...last).map { columns[$0] ?? "" }
        }
    }

    /// The shared string table. A string's characters can run on into the next
    /// CONTINUE record, which then opens with a fresh "16-bit or 8-bit" flag byte.
    private static func parseSST(_ segments: [[UInt8]]) -> [String] {
        var reader = SegmentReader(segments)
        guard reader.skip(4), let unique = reader.u32() else { return [] }
        var strings: [String] = []
        strings.reserveCapacity(Int(min(unique, 1_000_000)))
        for _ in 0..<unique {
            guard let text = reader.unicodeString(lengthBytes: 2) else { break }
            strings.append(text)
        }
        return strings
    }

    /// Excel's numbers as plain text: "250", "250.5", "46113".
    private static func format(_ value: Double) -> String {
        guard value.isFinite else { return "" }
        if value == value.rounded(), abs(value) < 1e15 { return String(Int64(value)) }
        return "\(value)"
    }

    /// RK: a 30-bit integer or the top 30 bits of a double, optionally ×100.
    private static func rk(_ raw: UInt32) -> Double {
        let value: Double = raw & 0x02 != 0
            ? Double(Int32(bitPattern: raw) >> 2)
            : Double(bitPattern: UInt64(raw & 0xFFFF_FFFC) << 32)
        return raw & 0x01 != 0 ? value / 100 : value
    }

    private static func double(_ bytes: [UInt8], _ offset: Int) -> Double {
        var bits: UInt64 = 0
        for index in 0..<8 { bits |= UInt64(bytes[offset + index]) << (8 * UInt64(index)) }
        return Double(bitPattern: bits)
    }

    private static func u16(_ bytes: [UInt8], _ offset: Int) -> Int {
        Int(bytes[offset]) | Int(bytes[offset + 1]) << 8
    }

    private static func u32(_ bytes: [UInt8], _ offset: Int) -> UInt32 {
        UInt32(bytes[offset]) | UInt32(bytes[offset + 1]) << 8 | UInt32(bytes[offset + 2]) << 16 | UInt32(bytes[offset + 3]) << 24
    }
}

/// Reads across record boundaries (SST + CONTINUE), knowing where each segment ends.
private nonisolated struct SegmentReader {
    private let segments: [[UInt8]]
    private var segment = 0
    private var position = 0

    init(_ segments: [[UInt8]]) {
        self.segments = segments
    }

    /// Moves to the next segment when this one is used up.
    private mutating func settle() {
        while segment < segments.count, position >= segments[segment].count {
            segment += 1
            position = 0
        }
    }

    mutating func byte() -> UInt8? {
        settle()
        guard segment < segments.count else { return nil }
        defer { position += 1 }
        return segments[segment][position]
    }

    mutating func skip(_ count: Int) -> Bool {
        for _ in 0..<count where byte() == nil { return false }
        return true
    }

    mutating func u16() -> Int? {
        guard let low = byte(), let high = byte() else { return nil }
        return Int(low) | Int(high) << 8
    }

    mutating func u32() -> UInt32? {
        guard let low = u16(), let high = u16() else { return nil }
        return UInt32(low) | UInt32(high) << 16
    }

    /// XLUnicodeRichExtendedString (with `lengthBytes` 2): character count, flags,
    /// optional rich-run and phonetic sizes, the characters, then the runs and
    /// phonetic data, which are skipped.
    mutating func unicodeString(lengthBytes: Int) -> String? {
        guard let count = lengthBytes == 2 ? u16() : byte().map(Int.init), let flags = byte() else { return nil }
        var wide = flags & 0x01 != 0
        let runs = flags & 0x08 != 0 ? (u16() ?? 0) : 0
        let phonetic = flags & 0x04 != 0 ? Int(u32() ?? 0) : 0

        var units: [UInt16] = []
        units.reserveCapacity(count)
        while units.count < count {
            // The characters ran into the next CONTINUE record, which opens by
            // restating whether they are 8- or 16-bit.
            if segment < segments.count, position >= segments[segment].count {
                segment += 1
                position = 0
                guard let continuedFlags = rawByte() else { return nil }
                wide = continuedFlags & 0x01 != 0
            }
            if wide {
                guard let low = rawByte(), let high = rawByte() else { return nil }
                units.append(UInt16(low) | UInt16(high) << 8)
            } else {
                guard let unit = rawByte() else { return nil }
                units.append(UInt16(unit))
            }
        }
        guard skip(runs * 4 + phonetic) else { return nil }
        return String(decoding: units, as: UTF16.self)
    }

    /// A byte from the current segment only, without moving to the next.
    private mutating func rawByte() -> UInt8? {
        guard segment < segments.count, position < segments[segment].count else { return nil }
        defer { position += 1 }
        return segments[segment][position]
    }
}
