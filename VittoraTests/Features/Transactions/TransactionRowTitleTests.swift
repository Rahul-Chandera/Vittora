import Foundation
import Testing
import VittoraCore
@testable import Vittora

/// Imported statement rows have a payee but no note; they must not all read "Transaction".
@Suite("Transaction row title")
struct TransactionRowTitleTests {
    private let dining = CategoryEntity(name: "Dining", icon: "fork.knife", colorHex: "#FF9500", type: .expense)

    @Test("note, then payee, then category, then Transaction")
    func order() {
        #expect(TransactionRowView.title(note: "Lunch", payeeName: "Chai Corner", category: dining) == ("Lunch", false))
        #expect(TransactionRowView.title(note: nil, payeeName: "Chai Corner", category: dining) == ("Chai Corner", false))
        #expect(TransactionRowView.title(note: "  ", payeeName: "Chai Corner", category: nil) == ("Chai Corner", false))
        #expect(TransactionRowView.title(note: nil, payeeName: nil, category: dining) == (dining.displayName, true))
        #expect(TransactionRowView.title(note: nil, payeeName: "", category: nil).isCategory == false)
        #expect(TransactionRowView.title(note: nil, payeeName: "", category: nil).text == String(localized: "Transaction"))
    }
}
