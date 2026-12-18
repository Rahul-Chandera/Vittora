import Foundation
import PDFKit
import VittoraCore

/// Reads a bank statement PDF (HDFC, ICICI, SBI, Axis and most others) into import rows.
///
/// A statement's table is rows of: date, narration, references, then amounts, with the
/// running balance last. The text of a PDF loses which column an amount sat in, so
/// whether a row is money out or money in comes from the balance: it falls by a
/// withdrawal and rises by a deposit. A row whose direction cannot be proven that way,
/// or from a "Dr"/"Cr" marker, is skipped and counted rather than guessed.
enum PDFStatementParser {

    enum ReadError: Error, Equatable {
        case unreadable
        case passwordRequired
        case wrongPassword
    }

    // MARK: - Text

    /// The document's text as visual lines, top to bottom, page by page.
    nonisolated static func lines(from data: Data, password: String?) throws(ReadError) -> [String] {
        guard let document = PDFDocument(data: data) else { throw .unreadable }
        if document.isLocked {
            guard let password, !password.isEmpty else { throw .passwordRequired }
            guard document.unlock(withPassword: password) else { throw .wrongPassword }
        }
        var lines: [String] = []
        for index in 0..<document.pageCount {
            if let page = document.page(at: index) {
                lines += visualLines(of: page)
            }
        }
        return lines
    }

    /// Rebuilds rows from where each piece of text is drawn. `PDFPage.string` follows the
    /// order the PDF wrote its text in, which for many statement generators is column by
    /// column, so a row's date, narration and amounts can land on separate lines. Pieces
    /// at the same height are one row, read left to right.
    nonisolated private static func visualLines(of page: PDFPage) -> [String] {
        guard let all = page.selection(for: page.bounds(for: .mediaBox)) else { return [] }
        let pieces: [(text: String, bounds: CGRect)] = all.selectionsByLine().compactMap { selection in
            guard let text = selection.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
            return (text, selection.bounds(for: page))
        }

        // PDF space has y growing upwards: the top row has the largest y.
        var rows: [[(text: String, bounds: CGRect)]] = []
        for piece in pieces.sorted(by: { $0.bounds.midY > $1.bounds.midY }) {
            if let anchor = rows.last?.first,
               abs(anchor.bounds.midY - piece.bounds.midY) < min(anchor.bounds.height, piece.bounds.height) * 0.5 {
                rows[rows.count - 1].append(piece)
            } else {
                rows.append([piece])
            }
        }
        return rows.map { row in
            row.sorted { $0.bounds.minX < $1.bounds.minX }.map(\.text).joined(separator: "  ")
        }
    }

    // MARK: - Rows

    nonisolated static func parse(lines: [String], locale: Locale) -> (rows: [ParsedCSVTransactionRow], invalidCount: Int) {
        struct Candidate {
            let lineNumber: Int
            let dateText: String
            let narration: String
            let amount: Decimal
            let marker: TransactionType?
            let balance: Decimal?
        }

        var openingBalance: Decimal?
        var candidates: [Candidate] = []
        for (index, rawLine) in lines.enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            let amounts = amountTokens(in: line)

            if openingBalance == nil, candidates.isEmpty,
               line.range(of: "opening balance", options: .caseInsensitive) != nil,
               let last = amounts.last {
                openingBalance = last.value
                continue
            }

            // ponytail: wrapped narration lines (no leading date) are dropped; the payee
            // comes from the first line. Join them if notes need the full narration.
            guard let dateRange = line.range(of: leadingDate, options: .regularExpression),
                  let firstAmount = amounts.first
            else { continue }

            let dateText = String(line[dateRange]).trimmingCharacters(in: .whitespaces)
            let narration = cleanedNarration(String(line[dateRange.upperBound..<firstAmount.range.lowerBound]))
            // The balance is last; the transaction amount is the last non-zero before it
            // (a statement may print 0.00 in the empty withdrawal or deposit column).
            let balance = amounts.count >= 2 ? amounts.last : nil
            let transaction = amounts.dropLast(amounts.count >= 2 ? 1 : 0).last(where: { $0.value != 0 })
            guard let transaction else { continue }
            candidates.append(Candidate(
                lineNumber: index + 1,
                dateText: dateText,
                narration: narration,
                amount: abs(transaction.value),
                marker: transaction.marker,
                // A balance marked Dr is overdrawn.
                balance: balance.map { $0.marker == .expense ? -abs($0.value) : $0.value }
            ))
        }

        let dayFirst = CSVTransactionImportMapper.slashDatesAreDayFirst(candidates.map(\.dateText), locale: locale)
        var dated = candidates.compactMap { candidate in
            CSVTransactionImportMapper.parseDate(candidate.dateText, dayFirst: dayFirst).map { (candidate, $0) }
        }
        var invalid = candidates.count - dated.count
        // Some banks list newest first; the balance arithmetic needs oldest first.
        if let first = dated.first?.1, let last = dated.last?.1, first > last {
            dated.reverse()
        }

        var rows: [ParsedCSVTransactionRow] = []
        var previousBalance = openingBalance
        for (candidate, date) in dated {
            var type: TransactionType?
            if let previousBalance, let balance = candidate.balance {
                let change = balance - previousBalance
                if abs(change) == candidate.amount { type = change < 0 ? .expense : .income }
            }
            type = type ?? candidate.marker
            if let balance = candidate.balance { previousBalance = balance }

            guard let type else {
                invalid += 1
                continue
            }
            let payee = CSVTransactionImportMapper.cleanedBankNarration(candidate.narration)
            rows.append(ParsedCSVTransactionRow(
                lineNumber: candidate.lineNumber,
                date: date,
                amount: candidate.amount,
                type: type,
                payeeName: payee,
                note: payee == candidate.narration ? nil : candidate.narration,
                categoryName: nil
            ))
        }
        return (rows, invalid)
    }

    // MARK: - Tokens

    /// 01/04/26, 1-4-2026, 01.04.2026, 01-Apr-2026, 1 Apr 2026, 01 Apr 26.
    nonisolated private static let leadingDate =
        #"^\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}\b|^\d{1,2}[\- ][A-Za-z]{3}[\- ]\d{2,4}\b"#

    private struct AmountToken {
        let value: Decimal
        let marker: TransactionType?
        let range: Range<String.Index>
    }

    /// Money always has two decimals on a statement, which tells it apart from
    /// reference numbers and dates: 1,23,456.78, 1234.50, -500.00, 2,000.00 Cr.
    nonisolated private static func amountTokens(in line: String) -> [AmountToken] {
        let pattern = #"(?<![\w.,/\-])-?(?:\d{1,3}(?:,\d{2,3})+|\d+)\.\d{2}(?![\d.])(?:\s?(?:Cr|Dr|CR|DR)\b)?"#
        var tokens: [AmountToken] = []
        var searchRange = line.startIndex..<line.endIndex
        while let range = line.range(of: pattern, options: .regularExpression, range: searchRange) {
            let raw = String(line[range])
            let upper = raw.uppercased()
            let marker: TransactionType? = upper.contains("DR") ? .expense : (upper.contains("CR") ? .income : nil)
            let digits = raw.filter { $0.isNumber || $0 == "." || $0 == "-" }
            if let value = Decimal(string: digits, locale: Locale(identifier: "en_US_POSIX")) {
                tokens.append(AmountToken(value: value, marker: marker, range: range))
            }
            searchRange = range.upperBound..<line.endIndex
        }
        return tokens
    }

    /// The narration column, without the value date and reference columns that sit
    /// between it and the amounts.
    nonisolated private static func cleanedNarration(_ raw: String) -> String {
        raw.split(separator: " ")
            .filter { token in
                let value = String(token)
                if value.range(of: #"^\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}$"#, options: .regularExpression) != nil { return false }
                if value.range(of: #"^\d{6,}$"#, options: .regularExpression) != nil { return false }
                return true
            }
            .joined(separator: " ")
    }
}
