import Foundation
import VittoraCore

@Observable @MainActor final class TransactionFormViewModel {
    var amountString: String = ""
    var type: TransactionType = .expense
    var date: Date = .now
    var selectedCategoryID: UUID?
    var selectedAccountID: UUID?
    var selectedPayeeID: UUID?
    var note: String = ""
    var tags: [String] = []
    var tagInput: String = ""
    var paymentMethod: PaymentMethod = .cash
    /// GST included in the expense, as typed. Empty means none recorded.
    var gstAmountString: String = ""
    var isQuickEntry: Bool = false
    var isEditing = false
    var editingID: UUID?
    var suggestedCategoryID: UUID?
    /// Predictive entry (M3.2.7): the payee, category and amount the user usually
    /// records at this hour on this weekday. Offered, never applied unasked.
    private(set) var entrySuggestion: PredictiveEntryEngine.Suggestion?
    /// Whether the last `suggestCategory()` call actually completed against the
    /// current input. Keeps "the categorizer never ran" distinguishable from "it
    /// ran and proposed nothing" — the two are different training signals and
    /// must not collapse. Only the create path records it.
    private(set) var didRunCategorySuggestion = false
    var duplicateWarning: [TransactionEntity] = []
    var isLoading = false
    var error: String?

    private var parsedAmount: Decimal? {
        Decimal(localizedAmount: amountString)
    }

    var canSave: Bool {
        guard let parsedAmount, parsedAmount > 0 else { return false }
        return selectedAccountID != nil && gstValidationMessage == nil
    }

    /// Only expenses carry claimable GST, and only in a GST country's currency.
    var showsGSTField: Bool {
        type == .expense && GSTCredits.applies(to: currencyCode)
    }

    var gstTaxName: String { GSTCredits.taxName(for: currencyCode) }

    private var gstEntered: Bool {
        showsGSTField && !gstAmountString.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var gstValidationMessage: String? {
        GSTCredits.validationMessage(
            gst: Decimal(localizedAmount: gstAmountString),
            entered: gstEntered,
            amount: parsedAmount
        )
    }

    /// What to store: nil when the field is hidden, empty or zero.
    private var gstAmountToSave: Decimal? {
        guard gstEntered, let gst = Decimal(localizedAmount: gstAmountString), gst > 0 else { return nil }
        return gst
    }

    /// Pre-selects a default account for a new transaction so the required
    /// account field is satisfied out of the box (Save otherwise stays disabled
    /// with no visible reason). No-op if the user already chose one or when
    /// editing an existing transaction. Matches `QuickEntryView` behaviour.
    func selectDefaultAccountIfNeeded(from accounts: [AccountEntity]) {
        guard selectedAccountID == nil, let first = accounts.first else { return }
        selectedAccountID = first.id
    }

    private let addUseCase: AddTransactionUseCase
    private let updateUseCase: UpdateTransactionUseCase
    private let smartCategorizeUseCase: SmartCategorizeUseCase
    private let duplicateDetectionUseCase: DuplicateDetectionUseCase
    private let transactionRepository: (any TransactionRepository)?
    private let currencyCode: String

    /// How far back predictive entry looks: about thirteen of each weekday, enough
    /// for a weekly habit to clear the engine's three-occurrence bar.
    static let entrySuggestionLookbackDays = 90

    init(
        addUseCase: AddTransactionUseCase,
        updateUseCase: UpdateTransactionUseCase,
        smartCategorizeUseCase: SmartCategorizeUseCase,
        duplicateDetectionUseCase: DuplicateDetectionUseCase,
        transactionRepository: (any TransactionRepository)? = nil,
        currencyCode: String = CurrencyDefaults.code
    ) {
        self.addUseCase = addUseCase
        self.updateUseCase = updateUseCase
        self.smartCategorizeUseCase = smartCategorizeUseCase
        self.duplicateDetectionUseCase = duplicateDetectionUseCase
        self.transactionRepository = transactionRepository
        self.currencyCode = currencyCode
    }

    func applyHandoffDraft(_ draft: HandoffDeepLink.Draft) {
        if let amount = draft.amount {
            amountString = amount
        }
        if let note = draft.note {
            self.note = note
        }
        if let categoryID = draft.categoryID {
            selectedCategoryID = categoryID
        }
        if let accountID = draft.accountID {
            selectedAccountID = accountID
        }
        if let date = draft.date {
            self.date = date
        }
        if let typeRaw = draft.type, let parsed = TransactionType(rawValue: typeRaw) {
            type = parsed
        }
    }

    func loadTransaction(_ entity: TransactionEntity) {
        isEditing = true
        editingID = entity.id
        amountString = "\(entity.amount)"
        type = entity.type
        date = entity.date
        selectedCategoryID = entity.categoryID
        selectedAccountID = entity.accountID
        selectedPayeeID = entity.payeeID
        note = entity.note ?? ""
        tags = entity.tags
        paymentMethod = entity.paymentMethod
        gstAmountString = entity.gstAmount.map { "\($0)" } ?? ""
    }

    func suggestCategory(
        payeeName: String? = nil,
        merchantText: String? = nil,
        rawOCRText: String? = nil
    ) async {
        guard let parsedAmount, parsedAmount > 0 else {
            suggestedCategoryID = nil
            didRunCategorySuggestion = false
            return
        }

        isLoading = true
        defer { isLoading = false }
        error = nil

        do {
            suggestedCategoryID = try await smartCategorizeUseCase.execute(
                SmartCategorizeRequest(
                    payeeID: selectedPayeeID,
                    payeeName: payeeName,
                    note: note.isEmpty ? nil : note,
                    merchantText: merchantText,
                    rawOCRText: rawOCRText,
                    amount: parsedAmount
                )
            )
            didRunCategorySuggestion = true
        } catch {
            // The categorizer did not produce an answer for the current input, and
            // `suggestedCategoryID` still holds whatever a previous call left there.
            // Clearing the flag makes this row record nil ("not instrumented")
            // rather than a stale or falsely-negative training label.
            didRunCategorySuggestion = false
            self.error = error.userFacingMessage(
                fallback: String(localized: "We couldn't suggest a category right now.")
            )
        }
    }

    /// What to persist alongside a newly created transaction. Nil unless the
    /// categorizer actually ran, so "no data" never masquerades as "no suggestion".
    var capturedCategorySuggestion: CategorySuggestion? {
        guard didRunCategorySuggestion else { return nil }
        guard let suggestedCategoryID else { return .noSuggestion }
        return .suggested(suggestedCategoryID)
    }

    /// Runs the categorizer once before a create, for surfaces that have no
    /// payee or note field to trigger it (both Quick Entry paths). Without this
    /// every quick-entry row records nil ("not instrumented") rather than
    /// `.noSuggestion`, and the 1.8.0 training corpus would be full-form only.
    ///
    /// Silent by design: this is instrumentation the user never asked for, so a
    /// categorizer failure must not raise an alert on the save the user did ask
    /// for. A failure leaves `didRunCategorySuggestion` false and the row
    /// records nil, which is the honest value.
    func captureCategorySuggestionIfNeeded() async {
        guard !isEditing, !didRunCategorySuggestion else { return }
        let previousError = error
        await suggestCategory()
        error = previousError
    }

    /// Looks for a habit to offer on a new expense that is still empty. Anything
    /// the user, a Handoff draft or a deep link has already filled in wins, so
    /// this never runs over it.
    ///
    /// Silent on failure: it is a hint the user did not ask for, and a fetch error
    /// must not raise an alert over the form they did ask for.
    func loadEntrySuggestion(now: Date = .now, calendar: Calendar = Calendar(identifier: .gregorian)) async {
        guard !isEditing, type == .expense, selectedPayeeID == nil, amountString.isEmpty,
              let transactionRepository else { return }
        let since = calendar.date(byAdding: .day, value: -Self.entrySuggestionLookbackDays, to: now) ?? now
        guard since < now,
              let history = try? await transactionRepository.fetchAll(
                filter: TransactionFilter(dateRange: since...now, types: [.expense])
              )
        else { return }
        entrySuggestion = PredictiveEntryEngine().suggest(
            at: now,
            history: history.map {
                .init(payeeID: $0.payeeID, categoryID: $0.categoryID, amount: $0.amount, date: $0.date)
            },
            calendar: calendar
        )
    }

    /// Fills in only the fields that are still empty, then withdraws the offer.
    func applyEntrySuggestion() {
        guard let suggestion = entrySuggestion else { return }
        if selectedPayeeID == nil { selectedPayeeID = suggestion.payeeID }
        if selectedCategoryID == nil { selectedCategoryID = suggestion.categoryID }
        if amountString.isEmpty, let amount = suggestion.amount { amountString = "\(amount)" }
        entrySuggestion = nil
    }

    func dismissEntrySuggestion() {
        entrySuggestion = nil
    }

    func checkDuplicates() async {
        guard let parsedAmount, parsedAmount > 0, let accountID = selectedAccountID else {
            duplicateWarning = []
            return
        }

        isLoading = true
        defer { isLoading = false }
        error = nil

        do {
            duplicateWarning = try await duplicateDetectionUseCase.execute(
                amount: parsedAmount,
                date: date,
                payeeID: selectedPayeeID,
                accountID: accountID
            )
        } catch {
            self.error = error.userFacingMessage(
                fallback: String(localized: "We couldn't check for duplicate transactions right now.")
            )
        }
    }

    func addTag() {
        let trimmed = tagInput.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !tags.contains(trimmed) else {
            return
        }
        tags.append(trimmed)
        tagInput = ""
    }

    func removeTag(_ tag: String) {
        tags.removeAll { $0 == tag }
    }

    func save() async throws {
        guard let parsedAmount, parsedAmount > 0, selectedAccountID != nil else {
            throw VittoraError.validationFailed(
                String(localized: "Amount must be greater than zero and an account must be selected.")
            )
        }

        if let gstValidationMessage {
            throw VittoraError.validationFailed(gstValidationMessage)
        }

        guard let accountID = selectedAccountID else {
            throw VittoraError.validationFailed(String(localized: "An account is required."))
        }

        if isEditing, let editingID = editingID {
            // Update existing transaction
            var updated = TransactionEntity(
                id: editingID,
                amount: parsedAmount,
                date: date,
                note: note.isEmpty ? nil : note,
                type: type,
                paymentMethod: paymentMethod,
                currencyCode: currencyCode,
                tags: tags,
                categoryID: selectedCategoryID,
                accountID: accountID,
                payeeID: selectedPayeeID,
                gstAmount: gstAmountToSave
            )
            updated.updatedAt = .now
            try await updateUseCase.execute(updated)
        } else {
            // Create new transaction
            _ = try await addUseCase.execute(
                amount: parsedAmount,
                type: type,
                date: date,
                categoryID: selectedCategoryID,
                accountID: accountID,
                payeeID: selectedPayeeID,
                note: note.isEmpty ? nil : note,
                tags: tags,
                paymentMethod: paymentMethod,
                currencyCode: currencyCode,
                categorySuggestion: capturedCategorySuggestion,
                gstAmount: gstAmountToSave
            )
        }
    }

    /// Drops the selected category when it does not belong to `type`.
    ///
    /// Switching Expense -> Income left the previously chosen expense category
    /// in `selectedCategoryID`, and `save()` writes that value straight through
    /// — so an income transaction could be stored carrying an expense category.
    /// The picker gave no hint, because the stale ID simply matched none of the
    /// rows it was showing.
    ///
    /// Takes the valid IDs rather than the categories themselves: the view owns
    /// the loaded lists, and this stays a pure decision the tests can drive.
    func clearCategoryIfIncompatible(validCategoryIDs: Set<UUID>) {
        guard let selected = selectedCategoryID else { return }
        if !validCategoryIDs.contains(selected) {
            selectedCategoryID = nil
        }
    }
}
