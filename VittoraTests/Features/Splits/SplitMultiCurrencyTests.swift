import Foundation
import Testing
import VittoraCore
@testable import Vittora

/// Multi-currency splits (M2.1.8): an expense keeps the currency it was paid in and the
/// rate fixed at entry; balances are worked out in the group's currency and must still
/// net to zero after conversion.
@MainActor
@Suite("Split multi-currency")
struct SplitMultiCurrencyTests {
    private let alice = UUID()
    private let bob = UUID()
    private let carol = UUID()
    private func money(_ text: String) -> Decimal { Decimal(string: text) ?? 0 }

    @Test("A converted expense's shares re-add to its converted total, to the cent")
    func convertedSharesBalance() {
        // ¥10,000 split three ways at 0.0061 EUR per yen = €61.00; 3,333.33 × 0.0061
        // rounds to 20.33 each, which would lose a cent without re-allocation.
        let shares = [
            SplitShare(memberID: alice, amount: money("3333.34")),
            SplitShare(memberID: bob, amount: money("3333.33")),
            SplitShare(memberID: carol, amount: money("3333.33")),
        ]
        let expense = GroupExpense(
            groupID: UUID(), paidByMemberID: alice, amount: 10_000, title: "Ryokan",
            shares: shares, currencyCode: "JPY", exchangeRate: money("0.0061")
        )
        #expect(expense.amountInGroupCurrency == 61)
        #expect(expense.sharesInGroupCurrency.map(\.amount) == [money("20.33"), money("20.33"), money("20.34")])
        #expect(SplitRounding.shareTotal(expense.sharesInGroupCurrency) == expense.amountInGroupCurrency)
    }

    @Test("An expense in the group's currency is left exactly as entered")
    func unconvertedExpenseUnchanged() {
        let shares = [SplitShare(memberID: alice, amount: money("12.50")), SplitShare(memberID: bob, amount: money("12.50"))]
        let expense = GroupExpense(groupID: UUID(), paidByMemberID: alice, amount: 25, title: "Lunch", shares: shares)
        #expect(!expense.isConverted)
        #expect(expense.amountInGroupCurrency == 25)
        #expect(expense.sharesInGroupCurrency == shares)
    }

    @Test("Balances mix currencies in the group's currency and net to zero")
    func mixedCurrencyBalances() {
        // Alice pays €90 for three; Bob pays ¥6,000 (€36.60 at 0.0061) for three.
        let euroDinner = GroupExpense(
            groupID: UUID(), paidByMemberID: alice, amount: 90, title: "Dinner",
            shares: [alice, bob, carol].map { SplitShare(memberID: $0, amount: 30) }
        )
        let yenTaxi = GroupExpense(
            groupID: UUID(), paidByMemberID: bob, amount: 6_000, title: "Taxi",
            shares: [alice, bob, carol].map { SplitShare(memberID: $0, amount: 2_000) },
            currencyCode: "JPY", exchangeRate: money("0.0061")
        )
        let transfers = SimplifyDebtsUseCase.simplify(expenses: [euroDinner, yenTaxi], memberIDs: [alice, bob, carol])

        // Net: Alice +60 − 12.20 = +47.80; Bob −30 + 24.40 = −5.60; Carol −30 − 12.20 = −42.20.
        let owedToAlice = transfers.filter { $0.toMemberID == alice }.reduce(Decimal(0)) { $0 + $1.amount }
        #expect(owedToAlice == money("47.80"))
        #expect(transfers.first { $0.fromMemberID == carol }?.amount == money("42.20"))
        #expect(transfers.first { $0.fromMemberID == bob }?.amount == money("5.60"))

        let summary = SplitGroupSummary(
            group: SplitGroup(name: "Tokyo", memberIDs: [alice, bob, carol], currencyCode: "EUR"),
            memberNames: [:], expenses: [euroDinner, yenTaxi], simplifiedBalances: transfers
        )
        #expect(summary.totalExpenses == money("126.60"))
    }

    @Test("Saving a foreign expense stores its currency and rate; a zero rate is refused")
    func useCaseStoresCurrencyAndRate() async throws {
        let repository = MockSplitGroupRepository()
        let useCase = AddGroupExpenseUseCase(splitGroupRepository: repository)
        let saved = try await useCase.execute(
            groupID: UUID(), paidByMemberID: alice, amount: 3_000, title: "Museum", date: .now,
            splitMethod: .equal, memberIDs: [alice, bob], note: nil,
            foreignCurrency: ("JPY", money("0.0061"))
        )
        #expect(saved.currencyCode == "JPY")
        #expect(saved.exchangeRate == money("0.0061"))
        #expect(repository.expenses.first?.currencyCode == "JPY")

        await #expect(throws: AddGroupExpenseUseCase.ExpenseError.self) {
            try await useCase.execute(
                groupID: UUID(), paidByMemberID: alice, amount: 3_000, title: "Museum", date: .now,
                splitMethod: .equal, memberIDs: [alice, bob], note: nil,
                foreignCurrency: ("JPY", 0)
            )
        }
    }

    @Test("The form prefills the saved rate, needs one to save, and converts the preview")
    func formRateHandling() {
        var rates = ExchangeRates(anchor: "EUR")
        rates.applyECB(["JPY": 160, "USD": money("1.08")], date: .now)
        let group = SplitGroup(name: "Tokyo", memberIDs: [alice, bob], currencyCode: "EUR")
        let vm = AddGroupExpenseViewModel(
            group: group, memberNames: [alice: "Alice", bob: "Bob"], groupCurrencyCode: "EUR",
            addExpenseUseCase: AddGroupExpenseUseCase(splitGroupRepository: MockSplitGroupRepository()),
            exchangeRates: rates
        )
        vm.title = "Taxi"
        vm.amountString = "3200"
        #expect(!vm.isForeignCurrency)
        #expect(vm.canSave)

        vm.expenseCurrencyCode = "JPY"
        #expect(vm.isForeignCurrency)
        #expect(vm.exchangeRate == money("0.00625"))
        #expect(vm.convertedAmount == 20)

        vm.rateString = ""
        #expect(!vm.canSave)

        vm.expenseCurrencyCode = "THB" // no rate held
        #expect(vm.rateString.isEmpty)
        #expect(!vm.canSave)
    }
}
