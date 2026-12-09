import Compression
import Foundation
import Testing
import VittoraCore
@testable import Vittora
#if canImport(UIKit)
import UIKit
#endif

/// Bank statements as PDF and Excel. A PDF's text loses which column an amount was in,
/// so direction comes from the running balance; a wrong guess there books a salary as
/// spending. These pin the direction, the date and the payee for each path.
@Suite("Statement PDF and Excel Import Tests")
@MainActor
struct StatementPDFExcelImportTests {
    private let indiaLocale = Locale(identifier: "en_IN")

    private func makeUseCase() -> ImportTransactionsFromCSVUseCase {
        let accounts = MockAccountRepository()
        let transactions = MockTransactionRepository()
        return ImportTransactionsFromCSVUseCase(
            addTransactionUseCase: AddTransactionUseCase(
                accountRepository: accounts,
                categoryRepository: MockCategoryRepository(),
                ledgerWriting: MockLedgerWriting(transactionRepository: transactions, accountRepository: accounts)
            ),
            duplicateDetectionUseCase: DuplicateDetectionUseCase(transactionRepository: transactions),
            payeeRepository: MockPayeeRepository(),
            categoryRepository: MockCategoryRepository()
        )
    }

    private func ymd(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    // MARK: - PDF rows

    @Test("PDF lines: the balance decides money out or in; value date and reference leave the narration")
    func pdfBalanceDirection() {
        let lines = [
            "HDFC BANK Ltd.  Statement of account",
            "Opening Balance  10,000.00",
            "Date  Narration  Chq./Ref.No.  Value Dt  Withdrawal Amt.  Deposit Amt.  Closing Balance",
            "01/04/26  UPI-SWIGGY-SWIGGY@AXISBANK-UTIB0000100-629812345678-PAYMENT  0000629812345678  01/04/26  250.00  9,750.00",
            "SWIGGY BANGALORE",
            "02/04/26  NEFT CR-ICIC0000001-ACME CORP-APR SALARY  N12345  02/04/26  1,50,000.00  1,59,750.00",
            "03/04/26  POS 416021XXXXXX1234 AMAZON PAY INDI  03/04/26  0.00  1,200.50  1,58,549.50",
            "Page 1 of 1",
        ]
        let parsed = PDFStatementParser.parse(lines: lines, locale: indiaLocale)

        #expect(parsed.invalidCount == 0)
        #expect(parsed.rows.count == 3)
        #expect(parsed.rows.map(\.type) == [.expense, .income, .expense])
        #expect(parsed.rows.map(\.amount) == [250, 150_000, Decimal(string: "1200.50")])
        #expect(parsed.rows.map(\.payeeName) == ["SWIGGY", "ACME CORP", "AMAZON PAY INDI"])
        #expect(parsed.rows[0].note == "UPI-SWIGGY-SWIGGY@AXISBANK-UTIB0000100-629812345678-PAYMENT")
        #expect(parsed.rows.map { ymd($0.date) } == ["2026-04-01", "2026-04-02", "2026-04-03"])
    }

    @Test("PDF lines newest first are read oldest first, so the balance still decides")
    func pdfNewestFirst() {
        let lines = [
            "05-Apr-2026  UPI/629812345678/Payment/swiggy@axis/Axis Bank  300.00  9,900.00",
            "04-Apr-2026  BY TRANSFER-NEFT-ACME CORP  200.00  10,200.00",
            "03-Apr-2026  TO TRANSFER-RENT  1,000.00  10,000.00",
            "Opening Balance  11,000.00",
        ]
        let parsed = PDFStatementParser.parse(lines: lines, locale: indiaLocale)

        // The opening balance line comes last here, so the oldest row has nothing to
        // compare against and no marker: it is skipped, not guessed.
        #expect(parsed.invalidCount == 1)
        #expect(parsed.rows.count == 2)
        #expect(parsed.rows.map { ymd($0.date) } == ["2026-04-04", "2026-04-05"])
        #expect(parsed.rows.map(\.type) == [.income, .expense])
        #expect(parsed.rows.map(\.amount) == [200, 300])
    }

    @Test("PDF lines: Dr/Cr markers decide when the balance cannot; a Dr balance is overdrawn")
    func pdfMarkers() {
        let lines = [
            "01.04.2026  ATM WDL  500.00 Dr  1,500.00 Cr",
            "02.04.2026  INTEREST CREDIT  12.00 Cr  1,512.00 Cr",
            "03.04.2026  CHEQUE RETURN  2,000.00 Dr  488.00 Dr",
        ]
        let parsed = PDFStatementParser.parse(lines: lines, locale: indiaLocale)

        #expect(parsed.invalidCount == 0)
        #expect(parsed.rows.map(\.type) == [.expense, .income, .expense])
        #expect(parsed.rows.map(\.amount) == [500, 12, 2000])
        #expect(parsed.rows.map { ymd($0.date) } == ["2026-04-01", "2026-04-02", "2026-04-03"])
    }

    @Test("PDF lines: a balance that doesn't move by the amount, with no marker, is skipped")
    func pdfInconsistentBalance() {
        let lines = [
            "Opening Balance  1,000.00",
            "01/04/2026  SOMETHING  100.00  1,000.00",
            "02/04/2026  NEXT  50.00  950.00",
        ]
        let parsed = PDFStatementParser.parse(lines: lines, locale: indiaLocale)

        #expect(parsed.invalidCount == 1)
        #expect(parsed.rows.count == 1)
        #expect(parsed.rows[0].type == .expense)
        #expect(parsed.rows[0].amount == 50)
    }

    #if canImport(UIKit)
    /// Draws statement rows as a real PDF, each cell at its own x, the way bank
    /// generators lay out a table.
    private func statementPDF(rows: [[String]], password: String? = nil) -> Data {
        let format = UIGraphicsPDFRendererFormat()
        if let password {
            format.documentInfo = [
                kCGPDFContextUserPassword as String: password,
                kCGPDFContextOwnerPassword as String: password,
            ]
        }
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 842, height: 595), format: format)
        let columns: [CGFloat] = [20, 90, 420, 500, 590, 690]
        let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 9)]
        return renderer.pdfData { context in
            context.beginPage()
            // Column by column, as many statement generators write: the text order then
            // differs from the visual rows, which the reader has to rebuild.
            for column in columns.indices {
                for (rowIndex, row) in rows.enumerated() where row.indices.contains(column) && !row[column].isEmpty {
                    (row[column] as NSString).draw(at: CGPoint(x: columns[column], y: 30 + CGFloat(rowIndex) * 16), withAttributes: attributes)
                }
            }
        }
    }

    private var pdfRows: [[String]] {
        [
            ["Opening Balance", "", "", "", "", "5,000.00"],
            ["Date", "Narration", "Value Dt", "Withdrawal", "Deposit", "Balance"],
            ["01/04/26", "UPI-ZOMATO-zomato@hdfc-HDFC0000001-6298", "01/04/26", "450.00", "", "4,550.00"],
            ["02/04/26", "NEFT CR-ICIC0000001-ACME CORP-SALARY", "02/04/26", "", "80,000.00", "84,550.00"],
        ]
    }

    @Test("A drawn PDF statement imports end to end: columns rebuilt into rows")
    func pdfEndToEnd() throws {
        let preview = try makeUseCase().preview(csvData: statementPDF(rows: pdfRows), profile: .pdf, locale: indiaLocale)

        #expect(preview.invalidRowCount == 0)
        #expect(preview.rows.map(\.type) == [.expense, .income])
        #expect(preview.rows.map(\.amount) == [450, 80_000])
        #expect(preview.rows.map(\.payeeName) == ["ZOMATO", "ACME CORP"])
    }

    @Test("A password-protected PDF asks for the password, refuses a wrong one, opens with the right one")
    func pdfPassword() throws {
        let data = statementPDF(rows: pdfRows, password: "ABCD1234")
        let useCase = makeUseCase()

        #expect(throws: CSVImportError.passwordRequired) {
            try useCase.preview(csvData: data, profile: .pdf, locale: indiaLocale)
        }
        #expect(throws: CSVImportError.wrongPassword) {
            try useCase.preview(csvData: data, profile: .pdf, password: "wrong", locale: indiaLocale)
        }
        let preview = try useCase.preview(csvData: data, profile: .pdf, password: "ABCD1234", locale: indiaLocale)
        #expect(preview.rows.count == 2)
    }
    #endif

    @Test("A file that is not a PDF is refused under the PDF profile")
    func pdfNotAPDF() {
        #expect(throws: CSVImportError.unsupportedFormat) {
            try makeUseCase().preview(csvData: Data("Date,Amount".utf8), profile: .pdf, locale: indiaLocale)
        }
    }

    // MARK: - Excel

    @Test("An .xlsx statement: preamble skipped, shared and inline strings, a skipped column, Excel day-count dates")
    func xlsxStatement() throws {
        let shared = ["HDFC BANK Ltd.", "Date", "Narration", "Withdrawal Amt.", "Deposit Amt.", "Closing Balance",
                      "UPI-SWIGGY-SWIGGY@AXISBANK-UTIB0000100-629812345678-PAYMENT", "02/04/26"]
        let sharedXML = """
        <?xml version="1.0" encoding="UTF-8"?><sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">\
        \(shared.map { "<si><t>\($0)</t></si>" }.joined())</sst>
        """
        // Row 3 has no cell in column C (the reference column is empty), and row 4's
        // narration is an inline string split into runs.
        let sheetXML = """
        <?xml version="1.0" encoding="UTF-8"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>\
        <row r="1"><c r="A1" t="s"><v>0</v></c></row>\
        <row r="2"><c r="A2" t="s"><v>1</v></c><c r="B2" t="s"><v>2</v></c><c r="C2" t="inlineStr"><is><t>Ref</t></is></c>\
        <c r="D2" t="s"><v>3</v></c><c r="E2" t="s"><v>4</v></c><c r="F2" t="s"><v>5</v></c></row>\
        <row r="3"><c r="A3"><v>46113</v></c><c r="B3" t="s"><v>6</v></c><c r="D3"><v>250</v></c><c r="F3"><v>9750.5</v></c></row>\
        <row r="4"><c r="A4" t="s"><v>7</v></c><c r="B4" t="inlineStr"><is><r><t>NEFT CR-ICIC0000001-</t></r><r><t>ACME CORP-SALARY</t></r></is></c>\
        <c r="E4"><v>150000</v></c><c r="F4"><v>159750.5</v></c></row>\
        </sheetData></worksheet>
        """
        let xlsx = ZipFixture.make([
            ("[Content_Types].xml", Data("<Types/>".utf8)),
            ("xl/sharedStrings.xml", Data(sharedXML.utf8)),
            ("xl/worksheets/sheet1.xml", Data(sheetXML.utf8)),
        ])

        let preview = try makeUseCase().preview(csvData: xlsx, profile: .bankStatement, locale: indiaLocale)

        #expect(preview.invalidRowCount == 0)
        #expect(preview.rows.count == 2)
        #expect(preview.rows.map { ymd($0.date) } == ["2026-04-01", "2026-04-02"])
        #expect(preview.rows.map(\.type) == [.expense, .income])
        #expect(preview.rows.map(\.amount) == [250, 150_000])
        #expect(preview.rows.map(\.payeeName) == ["SWIGGY", "ACME CORP"])
    }

    @Test("A .xls that is really an HTML table reads like a CSV")
    func htmlXLS() throws {
        let html = """
        <html><body><table>
        <tr><td colspan="4">State Bank of India</td></tr>
        <tr><th>Txn Date</th><th>Description</th><th>Debit</th><th>Credit</th><th>Balance</th></tr>
        <tr><td>25-Oct-2026</td><td><b>TO TRANSFER-UPI/DR/629812345678/BIGBASKET/UTIB/bigbasket@axis/Payment</b></td>
        <td>1,250.00</td><td>&nbsp;</td><td>48,750.00</td></tr>
        </table></body></html>
        """
        let preview = try makeUseCase().preview(csvData: Data(html.utf8), profile: .bankStatement, locale: indiaLocale)

        #expect(preview.rows.count == 1)
        #expect(preview.rows[0].payeeName == "BIGBASKET")
        #expect(preview.rows[0].type == .expense)
        #expect(preview.rows[0].amount == 1250)
    }

    @Test("Tab-separated text (another bank 'Excel' download) splits on tabs")
    func tabSeparated() throws {
        let tsv = "Txn Date\tDescription\tDebit\tCredit\tBalance\n25-Oct-2026\tSALARY ACME, OCT\t\t50,000.00\t98,750.00\n"
        let preview = try makeUseCase().preview(csvData: Data(tsv.utf8), profile: .bankStatement, locale: indiaLocale)

        #expect(preview.rows.count == 1)
        #expect(preview.rows[0].type == .income)
        #expect(preview.rows[0].amount == 50_000)
        #expect(preview.rows[0].payeeName == "SALARY ACME, OCT")
    }

    @Test("An Excel 97 .xls statement reads: shared strings split across records, RK, MULRK, formula text", arguments: [false, true])
    func legacyXLS(smallStreamInMiniStream: Bool) throws {
        let xls = BIFFFixture.statementWorkbook(useMiniStream: smallStreamInMiniStream)
        let preview = try makeUseCase().preview(csvData: xls, profile: .bankStatement, locale: indiaLocale)

        #expect(preview.invalidRowCount == 0)
        #expect(preview.rows.count == 2)
        #expect(preview.rows.map { ymd($0.date) } == ["2026-04-01", "2026-04-02"])
        #expect(preview.rows.map(\.type) == [.expense, .income])
        #expect(preview.rows.map(\.amount) == [250, 150_000])
        #expect(preview.rows.map(\.payeeName) == ["SWIGGY", "ACME CORP"])
        #expect(preview.rows[0].note == "UPI-SWIGGY-SWIGGY@AXISBANK-UTIB0000100-629812345678-PAYMENT")
    }

    @Test("An .xls that can't be read is refused with a way forward")
    func unreadableXLS() {
        let ole = Data([0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1] + Array(repeating: 0, count: 504))
        #expect(throws: CSVImportError.legacyExcel) {
            try makeUseCase().preview(csvData: ole, profile: .bankStatement, locale: indiaLocale)
        }
    }

    @Test("A corrupt .xlsx is refused, not read as text")
    func corruptXLSX() {
        let broken = Data([0x50, 0x4B, 0x03, 0x04] + Array(repeating: 0x41, count: 64))
        #expect(throws: CSVImportError.unsupportedFormat) {
            try makeUseCase().preview(csvData: broken, profile: .bankStatement, locale: indiaLocale)
        }
    }

    @Test("Excel day counts parse as dates, a time of day dropped")
    func excelSerialDates() throws {
        let date = try #require(CSVTransactionImportMapper.parseDate("46113", dayFirst: true))
        #expect(ymd(date) == "2026-04-01")
        let withTime = try #require(CSVTransactionImportMapper.parseDate("46113.75", dayFirst: true))
        #expect(ymd(withTime) == "2026-04-01")
    }

    @Test("A .pdf file picks the PDF profile")
    func pdfExtension() {
        #expect(CSVImportProfile.forFileExtension("PDF") == .pdf)
        #expect(CSVImportProfile.forFileExtension("xlsx") == nil)
    }
}

/// Writes a minimal zip (deflated entries, no CRCs; the reader doesn't check them).
private enum ZipFixture {
    static func make(_ files: [(String, Data)]) -> Data {
        var archive = Data()
        var central = Data()
        for (name, content) in files {
            let deflated = deflate(content)
            let offset = archive.count
            let nameBytes = Data(name.utf8)
            // Local header: signature, version, flags, method 8, time, date, CRC, sizes, name and extra lengths.
            archive += fields([(0x0403_4B50, 4), (20, 2), (0, 2), (8, 2), (0, 2), (0, 2), (0, 4),
                               (deflated.count, 4), (content.count, 4), (nameBytes.count, 2), (0, 2)])
            archive += nameBytes + deflated
            // Central directory entry: as above plus comment, disk, attributes and the local offset.
            central += fields([(0x0201_4B50, 4), (20, 2), (20, 2), (0, 2), (8, 2), (0, 2), (0, 2), (0, 4),
                               (deflated.count, 4), (content.count, 4), (nameBytes.count, 2), (0, 2), (0, 2),
                               (0, 2), (0, 2), (0, 4), (offset, 4)])
            central += nameBytes
        }
        let centralOffset = archive.count
        archive += central
        archive += fields([(0x0605_4B50, 4), (0, 2), (0, 2), (files.count, 2), (files.count, 2),
                           (central.count, 4), (centralOffset, 4), (0, 2)])
        return archive
    }

    /// Little-endian fields of the given byte widths.
    private static func fields(_ values: [(Int, Int)]) -> Data {
        var data = Data()
        for (value, width) in values {
            for byte in 0..<width {
                data.append(UInt8(truncatingIfNeeded: value >> (8 * byte)))
            }
        }
        return data
    }

    private static func deflate(_ data: Data) -> Data {
        let source = [UInt8](data)
        var output = [UInt8](repeating: 0, count: source.count + 1024)
        let count = source.withUnsafeBufferPointer { src in
            output.withUnsafeMutableBufferPointer { dst in
                compression_encode_buffer(dst.baseAddress!, dst.count, src.baseAddress!, src.count, nil, COMPRESSION_ZLIB)
            }
        }
        return Data(output.prefix(count))
    }

}

/// Builds an Excel 97 workbook: BIFF8 records inside an OLE compound file.
private enum BIFFFixture {
    static func statementWorkbook(useMiniStream: Bool) -> Data {
        let narration = "UPI-SWIGGY-SWIGGY@AXISBANK-UTIB0000100-629812345678-PAYMENT"
        let splitAt = 20
        let headers = ["Date", "Narration", "Withdrawal Amt.", "Deposit Amt.", "Closing Balance"]

        // SST: "HDFC BANK Ltd.", the narration (its characters split into a CONTINUE
        // record, which restates the width), a 16-bit string, then the headers.
        var sst = u32(8) + u32(8) + string8("HDFC BANK Ltd.")
        sst += u16(narration.utf8.count) + [0x00] + Array(narration.utf8.prefix(splitAt))
        var continuation: [UInt8] = [0x00] + Array(narration.utf8.dropFirst(splitAt))
        continuation += string16("धन")
        for header in headers { continuation += string8(header) }

        var stream = record(0x0809, u16(0x0600) + u16(0x0005) + Array(repeating: 0, count: 12))
        stream += record(0x00FC, sst) + record(0x003C, continuation)
        stream += record(0x000A, [])
        // A chart sheet first, which is skipped.
        stream += record(0x0809, u16(0x0600) + u16(0x0020) + Array(repeating: 0, count: 12))
        stream += record(0x000A, [])
        stream += record(0x0809, u16(0x0600) + u16(0x0010) + Array(repeating: 0, count: 12))
        stream += labelSST(row: 0, column: 0, index: 0)
        for column in 0..<5 { stream += labelSST(row: 2, column: column, index: 3 + column) }
        // Row 3: day-count date, the split narration, an integer RK withdrawal, a NUMBER balance.
        stream += record(0x0203, cell(3, 0) + double(46113))
        stream += labelSST(row: 3, column: 1, index: 1)
        stream += record(0x027E, cell(3, 2) + u32(250 << 2 | 0x02))
        stream += record(0x0203, cell(3, 4) + double(9750.5))
        // Row 4: a formula whose cached result is text, a 16-bit LABEL, and MULRK for
        // withdrawal 0, deposit 150000.00 and balance 159750.50 (both as cents ×100).
        let textResult: [UInt8] = [0x00, 0, 0, 0, 0, 0, 0xFF, 0xFF, 0, 0, 0, 0, 0, 0]
        stream += record(0x0006, cell(4, 0) + textResult)
        stream += record(0x0207, u16(8) + [0x00] + Array("02/04/26".utf8))
        stream += record(0x0204, cell(4, 1) + string16("NEFT CR-ICIC0000001-ACME CORP-SALARY"))
        var mulRK = u16(4) + u16(2)
        for rk in [0 << 2 | 0x02, 15_000_000 << 2 | 0x03, 15_975_050 << 2 | 0x03] {
            mulRK += u16(15)
            mulRK += u32(rk)
        }
        mulRK += u16(4)
        stream += record(0x00BD, mulRK)
        stream += record(0x000A, [])

        if !useMiniStream {
            // Excel pads the Workbook stream past the 4,096-byte mini-stream cutoff.
            stream += Array(repeating: 0, count: max(0, 4096 - stream.count))
        }
        return compoundFile(stream: stream, useMiniStream: useMiniStream)
    }

    private static func compoundFile(stream: [UInt8], useMiniStream: Bool) -> Data {
        let sector = 512
        let end: UInt32 = 0xFFFF_FFFE
        func padded(_ bytes: [UInt8], to size: Int) -> [UInt8] {
            bytes + Array(repeating: 0, count: (size - bytes.count % size) % size)
        }
        // Sector 0: FAT. Sector 1: directory. Mini layout: sector 2 mini FAT, then the
        // mini stream (the root entry's data). Regular layout: the stream from sector 2.
        let data = padded(stream, to: useMiniStream ? 64 : sector)
        let dataStart: UInt32 = useMiniStream ? 3 : 2
        let paddedData = padded(data, to: sector)
        let dataSectors = paddedData.count / sector

        var fat: [UInt32] = [0xFFFF_FFFD, end]
        if useMiniStream { fat.append(end) }
        for index in 0..<dataSectors {
            fat.append(index == dataSectors - 1 ? end : dataStart + UInt32(index) + 1)
        }
        fat += Array(repeating: 0xFFFF_FFFF, count: sector / 4 - fat.count)

        var header = [UInt8](repeating: 0, count: 512)
        func put(_ bytes: [UInt8], at offset: Int) { header.replaceSubrange(offset..<(offset + bytes.count), with: bytes) }
        put([0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1], at: 0)
        put([0x3E, 0x00, 0x03, 0x00, 0xFE, 0xFF, 0x09, 0x00, 0x06, 0x00], at: 0x18)   // versions, byte order, shifts
        put(u32(1), at: 0x2C)                         // FAT sectors
        put(u32(1), at: 0x30)                         // first directory sector
        put(u32(4096), at: 0x38)                      // mini stream cutoff
        put(u32(useMiniStream ? 2 : end), at: 0x3C)      // first mini FAT sector
        put(u32(useMiniStream ? 1 : 0), at: 0x40)        // mini FAT sectors
        put(u32(end), at: 0x44)                           // no DIFAT sectors
        put(u32(0), at: 0x4C)                         // DIFAT[0] = FAT in sector 0
        for index in 1..<109 { put(u32(0xFFFF_FFFF), at: 0x4C + index * 4) }

        func entry(_ name: String, type: UInt8, start: UInt32, size: Int) -> [UInt8] {
            var bytes = [UInt8](repeating: 0, count: 128)
            let units = Array(name.utf16) + [0]
            for (index, unit) in units.enumerated() {
                bytes[index * 2] = UInt8(unit & 0xFF)
                bytes[index * 2 + 1] = UInt8(unit >> 8)
            }
            bytes.replaceSubrange(0x40..<0x42, with: u16(units.count * 2))
            bytes[0x42] = type
            bytes.replaceSubrange(0x44..<0x50, with: Array(repeating: 0xFF, count: 12))
            bytes.replaceSubrange(0x74..<0x7C, with: u32(start) + u32(UInt32(size)))
            return bytes
        }
        let directory = entry("Root Entry", type: 5, start: useMiniStream ? dataStart : end, size: useMiniStream ? data.count : 0)
            + entry("Workbook", type: 2, start: useMiniStream ? 0 : dataStart, size: stream.count)
            + Array(repeating: 0, count: 256)

        var file = header + fat.flatMap { u32($0) } + directory
        if useMiniStream {
            let miniSectors = data.count / 64
            var miniFAT: [UInt32] = (0..<miniSectors).map { $0 == miniSectors - 1 ? end : UInt32($0 + 1) }
            miniFAT += Array(repeating: 0xFFFF_FFFF, count: sector / 4 - miniFAT.count)
            file += miniFAT.flatMap { u32($0) }
        }
        file += paddedData
        return Data(file)
    }

    private static func record(_ type: Int, _ payload: [UInt8]) -> [UInt8] { u16(type) + u16(payload.count) + payload }
    private static func cell(_ row: Int, _ column: Int) -> [UInt8] { u16(row) + u16(column) + u16(15) }
    private static func labelSST(row: Int, column: Int, index: Int) -> [UInt8] {
        record(0x00FD, cell(row, column) + u32(UInt32(index)))
    }
    private static func string8(_ text: String) -> [UInt8] { u16(text.utf8.count) + [0x00] + Array(text.utf8) }
    private static func string16(_ text: String) -> [UInt8] {
        u16(text.utf16.count) + [0x01] + text.utf16.flatMap { [UInt8($0 & 0xFF), UInt8($0 >> 8)] }
    }
    private static func double(_ value: Double) -> [UInt8] {
        (0..<8).map { UInt8(truncatingIfNeeded: value.bitPattern >> (8 * UInt64($0))) }
    }
    private static func u16(_ value: Int) -> [UInt8] { [UInt8(value & 0xFF), UInt8(value >> 8 & 0xFF)] }
    private static func u32(_ value: UInt32) -> [UInt8] { (0..<4).map { UInt8(truncatingIfNeeded: value >> (8 * UInt32($0))) } }
    private static func u32(_ value: Int) -> [UInt8] { u32(UInt32(truncatingIfNeeded: value)) }
}
