import Foundation
import SwiftData
import Testing
import VittoraCore
@testable import Vittora

/// Importing the same statement twice must add nothing the second time. Run
/// against the real SwiftData repositories and ledger store the app wires up,
/// not mocks: the mock-backed duplicate test only ever compared $5.00, which a
/// Double holds exactly. 82.40 parsed as 82.40000000000001, was stored as 82.4,
/// and so never matched itself on the next import (found in 1.9.1).
@MainActor
@Suite("Statement re-import duplicates (SwiftData)")
struct StatementReimportDuplicateTests {

    private let usLocale = Locale(identifier: "en_US")

    private func makeUseCase(_ container: ModelContainer) -> ImportTransactionsFromCSVUseCase {
        let accounts = SwiftDataAccountRepository(modelContainer: container)
        let categories = SwiftDataCategoryRepository(modelContainer: container)
        return ImportTransactionsFromCSVUseCase(
            addTransactionUseCase: AddTransactionUseCase(
                accountRepository: accounts,
                categoryRepository: categories,
                ledgerWriting: LedgerWriteStore(modelContainer: container)
            ),
            duplicateDetectionUseCase: DuplicateDetectionUseCase(
                transactionRepository: SwiftDataTransactionRepository(modelContainer: container)
            ),
            payeeRepository: SwiftDataPayeeRepository(modelContainer: container),
            categoryRepository: categories
        )
    }

    @Test("a statement imported twice adds nothing the second time")
    func secondImportSkipsEveryRow() async throws {
        let container = try ModelContainerConfig.makeContainer(inMemory: true)
        let account = AccountEntity(name: "Checking", type: .bank, balance: 0)
        try await SwiftDataAccountRepository(modelContainer: container).create(account)
        let csv = Data("""
        Date,Description,Debit,Credit
        12/14/2026,Bean Street Coffee,4.75,
        not a date,Unreadable Row,9.99,
        12/15/2026,Green Basket Market,82.40,
        12/16/2026,Metro Transit Card,30.00,
        """.utf8)

        let first = try await makeUseCase(container).execute(
            csvData: csv, profile: .bankStatement, accountID: account.id, currencyCode: "USD", locale: usLocale)
        #expect(first.importedCount == 3)
        #expect(first.skippedInvalidCount == 1)


        let second = try await makeUseCase(container).execute(
            csvData: csv, profile: .bankStatement, accountID: account.id, currencyCode: "USD", locale: usLocale)
        #expect(second.importedCount == 0)
        #expect(second.skippedDuplicateCount == 3)

        let stored = try await SwiftDataTransactionRepository(modelContainer: container).fetchAll(filter: nil)
        #expect(stored.count == 3)
        #expect(stored.map(\.amount).sorted() == ["4.75", "30.00", "82.40"].compactMap { Decimal(string: $0) })
    }

    @Test("statement amounts parse to exactly what the file says", arguments: [
        ("en_US", "82.40", "82.40"), ("en_US", "19.99", "19.99"), ("en_US", "0.10", "0.10"),
        ("en_US", "1,234.56", "1234.56"), ("en_US", "1,500", "1500"),
        ("en_IN", "1,23,456.78", "123456.78"), ("en_IN", "640.00", "640"),
        ("de_DE", "1.234,56", "1234.56"), ("de_DE", "82,40", "82.40"),
    ])
    func amountsAreExact(localeID: String, written: String, expected: String) throws {
        let csv = Data("Date,Description,Debit,Credit\n2026-12-15,Green Basket Market,\"\(written)\",\n".utf8)
        let preview = try makeUseCase(try ModelContainerConfig.makeContainer(inMemory: true))
            .preview(csvData: csv, profile: .bankStatement, locale: Locale(identifier: localeID))
        let amount = try #require(preview.rows.first?.amount)
        #expect(amount == Decimal(string: expected), "\(written) in \(localeID) parsed as \(amount)")
    }
}
