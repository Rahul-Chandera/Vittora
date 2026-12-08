import Foundation
import VittoraCore

/// GST paid on business expenses, totalled by quarter so a GST-registered freelancer
/// can claim it as an input tax credit (India), GST credit (Australia, New Zealand,
/// Singapore) or input tax credit on GST/HST (Canada).
nonisolated enum GSTCredits {
    /// Currencies of the countries with a GST. The app currency stands in for the
    /// country: it is what every amount the form records is in.
    static let currencies: Set<String> = ["INR", "AUD", "CAD", "NZD", "SGD"]

    static func applies(to currencyCode: String) -> Bool {
        currencies.contains(currencyCode.uppercased())
    }

    /// Canada charges HST in place of GST in some provinces; both are claimed together.
    static func taxName(for currencyCode: String) -> String {
        currencyCode.uppercased() == "CAD" ? String(localized: "GST/HST") : String(localized: "GST")
    }

    /// Why an entered GST amount can't be saved, or nil when it can (including empty).
    static func validationMessage(gst: Decimal?, entered: Bool, amount: Decimal?) -> String? {
        guard entered else { return nil }
        guard let gst, gst >= 0 else {
            return String(localized: "Enter the GST as an amount, like 180.00.")
        }
        if let amount, gst > amount {
            return String(localized: "GST can't be more than the expense it's part of.")
        }
        return nil
    }

    struct Quarter: Identifiable, Equatable {
        /// First day of the quarter's first month.
        let start: Date
        let total: Decimal
        /// Newest first.
        let transactions: [TransactionEntity]
        var id: Date { start }
    }

    /// Expenses carrying GST in `currencyCode`, grouped into calendar quarters, newest
    /// first. Calendar quarters line up with GST return periods in every supported
    /// country (India's April–June is its first quarter, Australia's July–September its
    /// first BAS quarter), so only the label differs, not the grouping.
    static func quarters(
        from transactions: [TransactionEntity],
        currencyCode: String,
        calendar: Calendar
    ) -> [Quarter] {
        let claimable = transactions.filter {
            $0.type == .expense && ($0.gstAmount ?? 0) > 0 && $0.currencyCode == currencyCode
        }
        let grouped = Dictionary(grouping: claimable) { quarterStart(of: $0.date, calendar: calendar) }
        return grouped.map { start, rows in
            Quarter(
                start: start,
                total: rows.reduce(Decimal(0)) { $0 + ($1.gstAmount ?? 0) },
                transactions: rows.sorted { $0.date > $1.date }
            )
        }
        .sorted { $0.start > $1.start }
    }

    static func quarterStart(of date: Date, calendar: Calendar) -> Date {
        let components = calendar.dateComponents([.year, .month], from: date)
        let month = components.month ?? 1
        let firstMonth = month - (month - 1) % 3
        return calendar.date(from: DateComponents(year: components.year, month: firstMonth, day: 1)) ?? date
    }
}
