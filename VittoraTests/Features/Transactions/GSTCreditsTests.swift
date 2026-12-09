import Foundation
import Testing
import VittoraCore
@testable import Vittora

@Suite("GST credits")
@MainActor
struct GSTCreditsTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Kolkata") ?? .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
    }

    private func expense(_ amount: Decimal, gst: Decimal?, on date: Date, currency: String = "INR",
                         type: TransactionType = .expense) -> TransactionEntity {
        TransactionEntity(amount: amount, date: date, type: type, currencyCode: currency, gstAmount: gst)
    }

    // MARK: - Quarters

    @Test("totals GST by calendar quarter, newest first, and leaves out what can't be claimed")
    func groupsByQuarter() {
        let rows = [
            expense(1_180, gst: 180, on: date(2026, 4, 2)),
            expense(590, gst: Decimal(string: "90.50"), on: date(2026, 6, 30)),
            expense(2_360, gst: 360, on: date(2026, 7, 1)),
            expense(500, gst: nil, on: date(2026, 5, 10)),                       // no GST recorded
            expense(500, gst: 0, on: date(2026, 5, 11)),                         // zero
            expense(5_000, gst: 900, on: date(2026, 5, 12), type: .income),      // GST collected, not paid
            expense(100, gst: 15, on: date(2026, 5, 13), currency: "USD"),       // another currency
        ]

        let quarters = GSTCredits.quarters(from: rows, currencyCode: "INR", calendar: calendar)

        #expect(quarters.map(\.start) == [date(2026, 7, 1), date(2026, 4, 1)])
        #expect(quarters.map(\.total) == [360, Decimal(string: "270.50")])
        #expect(quarters[1].transactions.map(\.date) == [date(2026, 6, 30), date(2026, 4, 2)])
    }

    @Test("a quarter starts on the first day of January, April, July or October")
    func quarterStarts() {
        #expect(GSTCredits.quarterStart(of: date(2027, 3, 31), calendar: calendar) == date(2027, 1, 1))
        #expect(GSTCredits.quarterStart(of: date(2026, 11, 15), calendar: calendar) == date(2026, 10, 1))
        #expect(GSTCredits.quarterStart(of: date(2026, 9, 30), calendar: calendar) == date(2026, 7, 1))
    }

    @Test("only GST countries' currencies get the field, and Canada says GST/HST")
    func currencies() {
        #expect(GSTCredits.applies(to: "INR"))
        #expect(GSTCredits.applies(to: "aud"))
        #expect(!GSTCredits.applies(to: "USD"))
        #expect(!GSTCredits.applies(to: "GBP"))
        #expect(GSTCredits.taxName(for: "CAD") == "GST/HST")
        #expect(GSTCredits.taxName(for: "INR") == "GST")
    }

    // MARK: - Form

    private func makeViewModel(currencyCode: String) async -> (TransactionFormViewModel, MockTransactionRepository, AccountEntity) {
        let txRepo = MockTransactionRepository()
        let accountRepo = MockAccountRepository()
        let categoryRepo = MockCategoryRepository()
        let ledger = MockLedgerWriting(transactionRepository: txRepo, accountRepository: accountRepo)
        let account = AccountEntity(name: "Current", type: .bank, balance: 10_000)
        await accountRepo.seed(account)
        let vm = TransactionFormViewModel(
            addUseCase: AddTransactionUseCase(
                accountRepository: accountRepo, categoryRepository: categoryRepo, ledgerWriting: ledger
            ),
            updateUseCase: UpdateTransactionUseCase(transactionRepository: txRepo, ledgerWriting: ledger),
            smartCategorizeUseCase: SmartCategorizeUseCase(
                transactionRepository: txRepo,
                ruleStore: InMemoryCategorizationRuleStore(),
                categoryRepository: categoryRepo
            ),
            duplicateDetectionUseCase: DuplicateDetectionUseCase(transactionRepository: txRepo),
            currencyCode: currencyCode
        )
        vm.selectedAccountID = account.id
        return (vm, txRepo, account)
    }

    @Test("an expense in rupees saves the GST typed in")
    func savesGST() async throws {
        let (vm, txRepo, _) = await makeViewModel(currencyCode: "INR")
        vm.amountString = "1180"
        vm.gstAmountString = "180"
        #expect(vm.showsGSTField)

        try await vm.save()

        #expect(await txRepo.transactions.first?.gstAmount == 180)
    }

    @Test("GST more than the expense, or not a number, can't be saved")
    func rejectsBadGST() async {
        let (vm, txRepo, _) = await makeViewModel(currencyCode: "INR")
        vm.amountString = "100"

        vm.gstAmountString = "180"
        #expect(vm.gstValidationMessage != nil)
        #expect(!vm.canSave)
        await #expect(throws: VittoraError.self) { try await vm.save() }

        vm.gstAmountString = "abc"
        #expect(!vm.canSave)

        vm.gstAmountString = ""
        #expect(vm.canSave)
        #expect(await txRepo.transactions.isEmpty)
    }

    @Test("income, and currencies without GST, never store it")
    func dropsHiddenGST() async throws {
        let (income, incomeRepo, _) = await makeViewModel(currencyCode: "INR")
        income.amountString = "5000"
        income.gstAmountString = "900"
        income.type = .income
        #expect(!income.showsGSTField)
        try await income.save()
        #expect(await incomeRepo.transactions.first?.gstAmount == nil)

        let (dollars, dollarRepo, _) = await makeViewModel(currencyCode: "USD")
        dollars.amountString = "100"
        dollars.gstAmountString = "10"
        #expect(!dollars.showsGSTField)
        try await dollars.save()
        #expect(await dollarRepo.transactions.first?.gstAmount == nil)
    }

    @Test("editing keeps the GST, and clearing the field removes it")
    func editRoundTrip() async throws {
        let (vm, txRepo, account) = await makeViewModel(currencyCode: "AUD")
        let original = TransactionEntity(
            amount: 110, type: .expense, currencyCode: "AUD", accountID: account.id, gstAmount: 10
        )
        await txRepo.seed(original)

        vm.loadTransaction(original)
        #expect(vm.gstAmountString == "10")
        vm.amountString = "220"
        try await vm.save()
        #expect(await txRepo.transactions.first?.gstAmount == 10)

        vm.gstAmountString = ""
        try await vm.save()
        #expect(await txRepo.transactions.first?.gstAmount == nil)
    }
}
