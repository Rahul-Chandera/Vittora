import Foundation
import VittoraCore

/// Per-member input row for a split expense form
struct MemberAllocationRow: Identifiable, Sendable {
    var id: UUID { memberID }
    let memberID: UUID
    let name: String
    /// User-entered value: percentage string, exact amount string, or shares string
    var inputValue: String = ""
    /// Computed allocation amount based on the current split method
    var calculatedAmount: Decimal = 0
}

@Observable
@MainActor
final class AddGroupExpenseViewModel {
    private let addExpenseUseCase: AddGroupExpenseUseCase
    let group: SplitGroup
    let memberNames: [UUID: String]
    /// The group's settlement currency (the app's main currency for older groups).
    let groupCurrencyCode: String
    private let exchangeRates: ExchangeRates

    // Form state
    var title = ""
    var amountString = ""
    var date = Date.now
    var selectedPayerID: UUID?
    var splitMethod: SplitMethod = .equal
    var allocations: [MemberAllocationRow] = []
    var note = ""
    var categoryID: UUID?
    /// Currency this expense was paid in. Amounts and splits are entered in it.
    var expenseCurrencyCode: String {
        didSet {
            guard expenseCurrencyCode != oldValue else { return }
            rateString = exchangeRates.rate(of: expenseCurrencyCode, in: groupCurrencyCode)
                .map { $0.formatted(.number.precision(.fractionLength(0...6)).grouping(.never)) } ?? ""
        }
    }
    /// Group-currency units per one unit of `expenseCurrencyCode`, prefilled from the
    /// saved exchange rates and editable. Fixed on the expense once saved.
    var rateString = ""

    var isSaving = false
    var error: String?

    private var parsedAmount: Decimal? {
        Decimal(localizedAmount: amountString)
    }

    /// Best-effort total for live split math in the UI while the user is typing.
    /// Persistence and `canSave` use `parsedAmount` so unparseable input never saves as zero.
    var amount: Decimal { parsedAmount ?? 0 }

    var isForeignCurrency: Bool { expenseCurrencyCode != groupCurrencyCode }

    var exchangeRate: Decimal? {
        guard let rate = Decimal(localizedAmount: rateString), rate > 0 else { return nil }
        return rate
    }

    /// The amount in the group's currency, for the preview under the rate.
    var convertedAmount: Decimal? {
        guard isForeignCurrency, let exchangeRate, let parsedAmount else { return nil }
        return GroupExpense(groupID: group.id, paidByMemberID: group.id, amount: parsedAmount, title: "",
                            exchangeRate: exchangeRate).amountInGroupCurrency
    }

    var canSave: Bool {
        guard let parsedAmount, parsedAmount > 0 else { return false }
        if isForeignCurrency && exchangeRate == nil { return false }
        return !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        selectedPayerID != nil
    }

    init(
        group: SplitGroup,
        memberNames: [UUID: String],
        groupCurrencyCode: String,
        addExpenseUseCase: AddGroupExpenseUseCase,
        exchangeRates: ExchangeRates = ExchangeRateStore.shared.rates
    ) {
        self.group = group
        self.memberNames = memberNames
        self.groupCurrencyCode = groupCurrencyCode
        self.expenseCurrencyCode = groupCurrencyCode
        self.exchangeRates = exchangeRates
        self.addExpenseUseCase = addExpenseUseCase
        self.selectedPayerID = group.memberIDs.first
        setupAllocations()
    }

    private func setupAllocations() {
        allocations = group.memberIDs.map { id in
            MemberAllocationRow(
                memberID: id,
                name: memberNames[id] ?? String(localized: "Unknown")
            )
        }
        recalculate()
    }

    func recalculate() {
        guard let parsedAmount, parsedAmount > 0, !allocations.isEmpty else {
            for i in allocations.indices { allocations[i].calculatedAmount = 0 }
            return
        }

        var customValues: [UUID: Decimal] = [:]
        for row in allocations {
            switch splitMethod {
            case .equal:
                break
            case .percentage:
                customValues[row.memberID] = Decimal(localizedAmount: row.inputValue)
                    ?? (100 / Decimal(allocations.count))
            case .exact:
                customValues[row.memberID] = Decimal(localizedAmount: row.inputValue) ?? 0
            case .shares:
                customValues[row.memberID] = Decimal(localizedAmount: row.inputValue) ?? 1
            }
        }

        guard let shares = try? addExpenseUseCase.calculateShares(
            amount: parsedAmount,
            method: splitMethod,
            memberIDs: group.memberIDs,
            customValues: customValues,
            currencyCode: expenseCurrencyCode
        ) else {
            for i in allocations.indices { allocations[i].calculatedAmount = 0 }
            return
        }

        let byMember = Dictionary(shares.map { ($0.memberID, $0.amount) }, uniquingKeysWith: { first, _ in first })
        for i in allocations.indices {
            allocations[i].calculatedAmount = byMember[allocations[i].memberID] ?? 0
        }
    }

    func save() async -> Bool {
        guard let parsedAmount, parsedAmount > 0, let payerID = selectedPayerID else { return false }
        var foreignCurrency: (code: String, exchangeRate: Decimal)?
        if isForeignCurrency {
            guard let exchangeRate else { return false }
            foreignCurrency = (expenseCurrencyCode, exchangeRate)
        }
        isSaving = true
        error = nil

        var customValues: [UUID: Decimal] = [:]
        for row in allocations {
            switch splitMethod {
            case .equal: break
            case .percentage:
                customValues[row.memberID] = Decimal(localizedAmount: row.inputValue) ?? (100 / Decimal(allocations.count))
            case .exact:
                customValues[row.memberID] = Decimal(localizedAmount: row.inputValue) ?? 0
            case .shares:
                customValues[row.memberID] = Decimal(localizedAmount: row.inputValue) ?? 1
            }
        }

        do {
            _ = try await addExpenseUseCase.execute(
                groupID: group.id,
                paidByMemberID: payerID,
                amount: parsedAmount,
                title: title,
                date: date,
                splitMethod: splitMethod,
                memberIDs: group.memberIDs,
                customValues: customValues,
                categoryID: categoryID,
                note: note.isEmpty ? nil : note,
                foreignCurrency: foreignCurrency
            )
            isSaving = false
            return true
        } catch {
            self.error = error.localizedDescription
            isSaving = false
            return false
        }
    }
}
