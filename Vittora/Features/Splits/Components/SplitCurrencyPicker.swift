import SwiftUI
import VittoraCore

/// Picks a currency for a split group or expense: the app's own list, plus every
/// currency the user holds an exchange rate for (Settings › Exchange Rates).
struct SplitCurrencyPicker: View {
    let title: String
    @Binding var selection: String

    static func options(including extra: [String] = []) -> [String] {
        let rates = ExchangeRateStore.shared.rates
        let codes = Set(["USD", "INR", "EUR", "GBP", "JPY", "CAD", "AUD", "SGD", "AED", rates.anchor]
            + rates.rates.keys + extra)
        return codes.sorted { displayName($0).localizedStandardCompare(displayName($1)) == .orderedAscending }
    }

    static func displayName(_ code: String) -> String {
        guard let name = Locale.current.localizedString(forCurrencyCode: code) else { return code }
        return "\(name) (\(code))"
    }

    var body: some View {
        Picker(title, selection: $selection) {
            ForEach(Self.options(including: [selection]), id: \.self) { code in
                Text(Self.displayName(code)).tag(code)
            }
        }
        .foregroundStyle(VColors.textPrimary)
    }
}
