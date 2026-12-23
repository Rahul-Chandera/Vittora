import Foundation

/// Compact amounts for chart axis labels.
///
/// The system style matches how full amounts read elsewhere in the app: "USD"
/// where the language writes it that way, and lakh in India rather than "150k".
///
/// One decimal place at most, never rounded to whole thousands: an axis running
/// 0 / 500 / 1,000 / 1,500 / 2,000 once printed "$2k" for both 1,500 and 2,000.
enum ChartAxisAmount {
    nonisolated static func compact(
        _ amount: Double,
        currencyCode: String,
        locale: Locale = .autoupdatingCurrent
    ) -> String {
        amount.formatted(
            .currency(code: currencyCode)
                .notation(.compactName)
                .precision(.fractionLength(0...1))
                .locale(locale)
        )
    }
}
