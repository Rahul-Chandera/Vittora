import SwiftUI
import VittoraCore

/// GST paid on business expenses, by quarter: the figure a GST-registered freelancer
/// claims back on each return.
struct GSTCreditsReportView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dependencies) private var dependencies
    @Environment(\.currencyCode) private var currencyCode
    @State private var quarters: [GSTCredits.Quarter]?
    @State private var payeeNames: [UUID: String] = [:]
    @State private var error: String?

    private var taxName: String { GSTCredits.taxName(for: currencyCode) }

    var body: some View {
        Group {
            if let quarters {
                if quarters.isEmpty {
                    VEmptyState(
                        icon: "doc.text.magnifyingglass",
                        title: String(localized: "No \(taxName) Recorded"),
                        subtitle: String(localized: "Add the \(taxName) from the tax invoice when you record a business expense, and it's totalled here by quarter.")
                    )
                } else {
                    List(quarters) { quarter in
                        Section {
                            LabeledContent(String(localized: "\(taxName) paid")) {
                                Text(CurrencyFormatter.format(quarter.total, currencyCode: currencyCode))
                                    .font(VTypography.bodyBold)
                                    .foregroundStyle(VColors.textPrimary)
                            }
                            ForEach(quarter.transactions) { transaction in
                                row(transaction)
                            }
                        } header: {
                            Text(quarterLabel(quarter.start))
                        }
                    }
                }
            } else {
                ProgressView().tint(VColors.primary)
            }
        }
        .background(VColors.groupedBackground)
        .navigationTitle(String(localized: "\(taxName) Credits"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task(id: appState.transactionsRefreshVersion) { await load() }
        .errorAlert(message: $error)
    }

    private func row(_ transaction: TransactionEntity) -> some View {
        let name = transaction.payeeID.flatMap { payeeNames[$0] }
            ?? transaction.note
            ?? String(localized: "Expense")
        let gst = CurrencyFormatter.format(transaction.gstAmount ?? 0, currencyCode: currencyCode)
        let amount = CurrencyFormatter.format(transaction.amount, currencyCode: currencyCode)
        let date = transaction.date.formatted(date: .abbreviated, time: .omitted)
        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .foregroundStyle(VColors.textPrimary)
                    .adaptiveLineLimit(1)
                Text(String(localized: "\(date) · \(amount)"))
                    .font(VTypography.caption1)
                    .foregroundStyle(VColors.textSecondary)
            }
            Spacer()
            Text(gst)
                .foregroundStyle(VColors.textPrimary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "\(name), \(date), \(amount), \(taxName) \(gst)"))
    }

    private func quarterLabel(_ start: Date) -> String {
        // The quarter's last day: an open upper bound on the next quarter's first day
        // would still print that month.
        let end = Calendar.current.date(byAdding: DateComponents(month: 3, day: -1), to: start) ?? start
        return (start..<end).formatted(.interval.month(.abbreviated).year())
    }

    private func load() async {
        do {
            // ponytail: loads every expense and filters in memory; add a GST predicate
            // to the repository if this gets slow on large ledgers.
            let expenses = try await dependencies.reportingTransactionRepository.fetchAll(
                filter: TransactionFilter(types: [.expense])
            )
            let payees = try await dependencies.payeeRepository.fetchAll()
            payeeNames = Dictionary(payees.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
            quarters = GSTCredits.quarters(from: expenses, currencyCode: currencyCode, calendar: .current)
        } catch {
            quarters = []
            self.error = error.userFacingMessage(
                fallback: String(localized: "We couldn't load your \(taxName) credits.")
            )
        }
    }
}
