import SwiftUI
import VittoraCore

struct TransactionFormView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dependencies) private var dependencies: DependencyContainer
    @Environment(\.dismiss) private var dismiss
    @Environment(\.currencyCode) private var currencyCode
    @State private var vm: TransactionFormViewModel?
    @State private var accounts: [AccountEntity] = []
    @State private var categories: (expense: [CategoryEntity], income: [CategoryEntity]) = ([], [])
    @State private var payees: [PayeeEntity] = []
    @State private var isLoadingData = false
    @State private var showAccountPicker = false
    @State private var showCategoryPicker = false
    @State private var showPayeePicker = false
    @State private var showAddPayee = false
    @State private var showAddAccount = false
    @State private var autoFocusAmount: Bool

    /// Tags for the "Add New…" rows at the foot of the Account and Payee
    /// pickers. Selecting one opens the add sheet rather than changing the
    /// selection: the previous value is restored immediately, and the sheet's
    /// completion handler selects whatever was just created.
    ///
    /// These replaced standalone "Add Account" / "Add Payee" rows in the
    /// Details section, which read as list items rather than buttons.
    private static let addAccountTag = UUID()
    private static let addPayeeTag = UUID()

    let transactionID: UUID?
    let initialType: TransactionType?
    /// Show a Cancel button. Only pass `true` when presenting modally; a pushed
    /// form already has a back button, so Cancel would be a duplicate.
    let showsCancelButton: Bool

    init(
        transactionID: UUID? = nil,
        initialType: TransactionType? = nil,
        showsCancelButton: Bool = false
    ) {
        self.transactionID = transactionID
        self.initialType = initialType
        self.showsCancelButton = showsCancelButton
        // New transaction only. Opening the keyboard over an existing one,
        // which the user came to read or to change some other field on,
        // would be in the way.
        _autoFocusAmount = State(initialValue: transactionID == nil)
    }

    var body: some View {
        Group {
            if let vm = vm {
                Form {
                    Group {
                        Section {
                            AmountInputView(
                                amountString: Bindable(vm).amountString,
                                currencyCode: currencyCode,
                                type: vm.type,
                                textFieldAccessibilityIdentifier: "transaction-amount-field",
                                autoFocus: $autoFocusAmount
                            )

                            TransactionTypePicker(type: Bindable(vm).type)
                                .accessibilityIdentifier("transaction-type-picker")

                            Toggle("Quick Entry", isOn: Bindable(vm).isQuickEntry)
                                .accessibilityIdentifier("transaction-quick-entry-toggle")
                        }

                        if !vm.isQuickEntry, vm.selectedPayeeID == nil,
                           let suggestion = vm.entrySuggestion {
                            entrySuggestionSection(vm, suggestion)
                        }

                        if vm.isQuickEntry {
                            quickEntryContent(vm)
                        } else {
                            fullFormContent(vm)
                        }

                        if !vm.duplicateWarning.isEmpty {
                            Section {
                                VStack(alignment: .leading, spacing: VSpacing.sm) {
                                    Label(String(localized: "Duplicate detected"), systemImage: "exclamationmark.triangle.fill")
                                        .foregroundColor(VColors.warning)
                                        .font(VTypography.caption1)

                                    Text(String(localized: "Similar transaction(s) found. Review before saving."))
                                        .font(VTypography.caption2)
                                        .foregroundColor(VColors.textSecondary)
                                }
                                .padding(VSpacing.sm)
                            }
                        }
                    }
                    .vListContentTint()
                }
                .vListSelectionTint()
                .headerProminence(.increased)
                .tint(VColors.textCursor)
                // Without an explicit title the pushed form inherits the
                // window's ("Vittora") on macOS.
                .navigationTitle(transactionID != nil
                    ? String(localized: "Edit Transaction")
                    : String(localized: "New Transaction"))
                #if os(iOS) || os(visionOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    // Only when presented modally — a pushed form already has a
                    // back button, so Cancel would be a duplicate top-left button.
                    if showsCancelButton {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(String(localized: "Cancel")) {
                                dismiss()
                            }
                            .keyboardShortcut(.cancelAction)
                            .accessibilityIdentifier("transaction-form-cancel-button")
                            .vDialogCancelButton()
                        }
                        .vDialogToolbarItem()
                    }

                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task {
                                do {
                                    await vm.captureCategorySuggestionIfNeeded()
                                    try await vm.save()
                                    let paywallEvent: ConversionEventResult?
                                    if !vm.isEditing {
                                        paywallEvent = await dependencies.conversionEventRecorder.afterTransactionCreated()
                                    } else {
                                        paywallEvent = nil
                                    }
                                    await dependencies.refreshBudgetThresholdAlerts()
                                    appState.notifyChanged([.transactions, .accounts, .budgets])
                                    dependencies.hapticService.success()
                                    dismiss()
                                    dependencies.paywallPresenter.present(paywallEvent)
                                    if !vm.isEditing {
                                        await dependencies.reviewPrompter.afterTransactionSaved(
                                            paywallShowing: dependencies.paywallPresenter.milestone != nil,
                                            presenter: dependencies.reviewPromptPresenter
                                        )
                                    }
                                } catch {
                                    vm.error = error.userFacingMessage(
                                        fallback: String(localized: "We couldn't save this transaction.")
                                    )
                                    dependencies.hapticService.error()
                                }
                            }
                        } label: {
                            Text(String(localized: "Save"))
                        }
                        .disabled(!vm.canSave)
                        .keyboardShortcut(.defaultAction)
                        .accessibilityHint(
                            vm.canSave
                                ? String(localized: "Saves this transaction")
                                : String(localized: "Enter an amount first")
                        )
                        .accessibilityIdentifier("transaction-form-save-button")
                        .vDialogConfirmButton()
                    }
                    .vDialogToolbarItem()
                }
                .overlay {
                    if vm.isLoading {
                        ProgressView()
                            .tint(VColors.primary)
                    }
                }
            } else {
                ProgressView()
                    .tint(VColors.primary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onChange(of: vm?.type) { _, newType in
            // Drop a category that does not belong to the new type. Without
            // this, choosing an expense category and then switching to Income
            // saved an income transaction carrying an expense category — the
            // picker simply showed no selection while the ID stayed set.
            guard let vm, let newType else { return }
            let valid = newType == .income ? categories.income : categories.expense
            vm.clearCategoryIfIncompatible(validCategoryIDs: Set(valid.map(\.id)))
        }
        .accessibilityIdentifier("transaction-form-root")
        .errorAlert(message: transactionErrorBinding)
        .advertisesHandoff(transactionDraftHandoffRoute, isActive: transactionID == nil)
        .sheet(isPresented: $showAddPayee) {
            NavigationStack {
                PayeeFormView {
                    Task { await reloadPayeesSelectingNewest() }
                }
            }
        }
        .sheet(isPresented: $showAddAccount) {
            NavigationStack {
                AccountFormView(showsCancelButton: true) {
                    Task { await reloadAccountsSelectingNewest() }
                }
            }
        }
        .task {
            if vm == nil {
                vm = createViewModel()
                if let vm {
                    if transactionID == nil, let initialType {
                        vm.type = initialType
                    }
                    if let draft = appState.pendingTransactionDraft, transactionID == nil {
                        vm.applyHandoffDraft(draft)
                        appState.clearPendingTransactionDraft()
                    }
                    if let transactionID = transactionID {
                        await loadTransactionData(vm, transactionID: transactionID)
                    }
                    await loadPickerData()
                    if transactionID == nil {
                        await vm.loadEntrySuggestion()
                    }
                }
            }
        }
    }

    /// Predictive entry (M3.2.7). The whole row applies the suggestion, like the
    /// category suggestion below it; the reason says why it is being offered
    /// rather than presenting a guess as fact.
    @ViewBuilder
    private func entrySuggestionSection(
        _ vm: TransactionFormViewModel,
        _ suggestion: PredictiveEntryEngine.Suggestion
    ) -> some View {
        let summary = [
            payeeName(for: suggestion.payeeID),
            (categories.expense + categories.income).first { $0.id == suggestion.categoryID }?.displayName,
            suggestion.amount?.formatted(currencyCode: currencyCode),
        ]
        .compactMap { $0 }
        .joined(separator: " · ")

        Section {
            HStack(spacing: VSpacing.md) {
                Button {
                    vm.applyEntrySuggestion()
                } label: {
                    HStack(spacing: VSpacing.md) {
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundColor(VColors.primaryOnSurface)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: VSpacing.xxs) {
                            Text(summary)
                                .foregroundColor(VColors.textPrimary)
                            Text(suggestion.reason)
                                .font(VTypography.caption1)
                                .foregroundColor(VColors.textSecondary)
                        }
                        Spacer(minLength: 0)
                        Text(String(localized: "Use"))
                            .fontWeight(.semibold)
                            .foregroundColor(VColors.primaryOnSurface)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "Suggested entry: \(summary)"))
                .accessibilityHint(suggestion.reason)
                .accessibilityIdentifier("transaction-entry-suggestion")

                Button {
                    vm.dismissEntrySuggestion()
                } label: {
                    Image(systemName: "xmark")
                        .foregroundColor(VColors.textSecondary)
                        // The glyph is ~17 pt; the tap target must be 44 pt
                        // (the accessibility audit flagged "Hit area is too small").
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(String(localized: "Dismiss suggestion"))
                .accessibilityIdentifier("transaction-entry-suggestion-dismiss")
            }
        }
    }

    private var transactionDraftHandoffRoute: HandoffDeepLink.Route? {
        guard transactionID == nil, let vm else { return nil }
        return .transactionDraft(
            HandoffDeepLink.Draft(
                amount: vm.amountString.isEmpty ? nil : vm.amountString,
                note: vm.note.isEmpty ? nil : vm.note,
                categoryID: vm.selectedCategoryID,
                accountID: vm.selectedAccountID,
                date: vm.date,
                type: vm.type.rawValue
            )
        )
    }

    @ViewBuilder
    private func quickEntryContent(_ vm: TransactionFormViewModel) -> some View {
        Section {
            Picker(String(localized: "Category"), selection: Bindable(vm).selectedCategoryID) {
                Text(String(localized: "Select category")).tag(UUID?.none)
                // Match the type, like the full form does. This was hardcoded
                // to categories.expense, so Quick Entry offered expense
                // categories even for an income transaction.
                ForEach(vm.type == .income ? categories.income : categories.expense) { category in
                    HStack {
                        Image(systemName: category.icon)
                            .foregroundColor(Color(hex: category.colorHex) ?? .blue)
                        Text(category.displayName)
                    }
                    .tag(UUID?(category.id))
                }
            }
            .accessibilityIdentifier("transaction-category-picker")

            Picker(String(localized: "Account"), selection: Bindable(vm).selectedAccountID) {
                Text(String(localized: "Select account")).tag(UUID?.none)
                ForEach(accounts) { account in
                    Text(account.name).tag(UUID?(account.id))
                }
            }
            .accessibilityIdentifier("transaction-account-picker")
        }
    }

    @ViewBuilder
    private func fullFormContent(_ vm: TransactionFormViewModel) -> some View {
        Section {
            Picker(String(localized: "Category"), selection: Bindable(vm).selectedCategoryID) {
                Text(String(localized: "None")).tag(UUID?.none)
                let relevantCategories = vm.type == .income ? categories.income : categories.expense
                ForEach(relevantCategories) { category in
                    HStack {
                        Image(systemName: category.icon)
                            .foregroundColor(Color(hex: category.colorHex) ?? .blue)
                            .accessibilityHidden(true)
                        Text(category.displayName)
                    }
                    .tag(UUID?(category.id))
                }
            }
            .accessibilityIdentifier("transaction-category-picker")

            Picker(String(localized: "Account"), selection: Bindable(vm).selectedAccountID) {
                Text(String(localized: "Select account")).tag(UUID?.none)
                ForEach(accounts) { account in
                    Text(account.name).tag(UUID?(account.id))
                }
                Text(String(localized: "Add New Account")).tag(UUID?(Self.addAccountTag))
            }
            .accessibilityIdentifier("transaction-account-picker")
            .onChange(of: vm.selectedAccountID) { previous, current in
                guard current == Self.addAccountTag else { return }
                // Restore first: the sentinel is a command, never a value. The
                // guard stops the restore from re-entering this handler.
                vm.selectedAccountID = previous
                showAddAccount = true
            }

            // Native Picker with its own label, not a hand-rolled row: SwiftUI
            // wraps the label and control itself at accessibility text sizes.
            // A custom Text + control row needs an AnyLayout flip to do the
            // same, and XCTest's Dynamic Type audit reads that shape change as
            // a non-scaling font. accessibilityValue still gives VoiceOver the
            // "Payee, <name>" pairing this row was rewritten for.
            Picker(String(localized: "Payee"), selection: Bindable(vm).selectedPayeeID) {
                Text(String(localized: "None")).tag(UUID?.none)
                ForEach(payees) { payee in
                    Text(payee.name).tag(UUID?(payee.id))
                }
                Text(String(localized: "Add New Payee")).tag(UUID?(Self.addPayeeTag))
            }
            .accessibilityValue(payeeName(for: vm.selectedPayeeID) ?? String(localized: "None"))
            .accessibilityIdentifier("transaction-payee-picker")
            .onChange(of: vm.selectedPayeeID) { previous, current in
                // The sentinel check lives inside this handler rather than in a
                // second .onChange: two handlers on one value have no defined
                // order, and the suggestion below must never run for a sentinel.
                if current == Self.addPayeeTag {
                    vm.selectedPayeeID = previous
                    showAddPayee = true
                    return
                }
                Task {
                    await vm.suggestCategory(payeeName: payeeName(for: vm.selectedPayeeID))
                    await vm.checkDuplicates()
                }
            }

            if let suggestedID = vm.suggestedCategoryID,
               let suggested = (categories.expense + categories.income).first(where: { $0.id == suggestedID }) {
                Button {
                    vm.selectedCategoryID = suggestedID
                } label: {
                    HStack {
                        Image(systemName: "lightbulb.fill")
                            .foregroundColor(VColors.warning)
                            .accessibilityHidden(true)
                        Text(String(localized: "Suggested: \(suggested.displayName)"))
                            .foregroundColor(VColors.textPrimary)
                        Spacer()
                    }
                }
                .accessibilityLabel(String(localized: "Suggested category: \(suggested.displayName)"))
            }
        } header: {
            formSectionHeader(String(localized: "Details"))
        }

        Section {
            DatePicker(
                String(localized: "Date"),
                selection: Bindable(vm).date,
                displayedComponents: [.date]
            )

            Picker(String(localized: "Payment Method"), selection: Bindable(vm).paymentMethod) {
                ForEach(PaymentMethod.allCases, id: \.self) { method in
                    Text(method.displayName).tag(method)
                }
            }
        } header: {
            formSectionHeader(String(localized: "Date & Payment"))
        }

        if vm.showsGSTField {
            Section {
                TextField(
                    String(localized: "\(vm.gstTaxName) paid"),
                    text: Bindable(vm).gstAmountString,
                    prompt: Text(String(localized: "Optional")).foregroundStyle(VColors.placeholderText)
                )
                .vFormField()
                #if os(iOS)
                .keyboardType(.decimalPad)
                #endif
                .accessibilityIdentifier("transaction-gst-field")
            } header: {
                formSectionHeader(vm.gstTaxName)
            } footer: {
                // Explicit colour: the system footer grey only nearly passes the contrast audit.
                Text(vm.gstValidationMessage
                    ?? String(localized: "The \(vm.gstTaxName) on the tax invoice, if this is a business expense you can claim it on. Reports totals it by quarter."))
                    .foregroundStyle(VColors.textSecondary)
            }
        }

        Section {
            TextField(String(localized: "Notes"), text: Bindable(vm).note, prompt: Text(String(localized: "Notes")).foregroundStyle(VColors.placeholderText), axis: .vertical)
                .vFormField()
                .lineLimit(3...5)
                .accessibilityIdentifier("transaction-note-field")
                .task(id: vm.note) {
                    // Debounce: .task(id:) cancels the previous run on every
                    // keystroke, so this only reaches suggestCategory once the
                    // user pauses.
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else { return }
                    await vm.suggestCategory(payeeName: payeeName(for: vm.selectedPayeeID))
                }
        } header: {
            formSectionHeader(String(localized: "Notes"))
        }

        Section {
            TagInputView(
                tags: Bindable(vm).tags,
                tagInput: Bindable(vm).tagInput,
                onAddTag: { vm.addTag() }
            )
        } header: {
            formSectionHeader(String(localized: "Tags"))
        }
    }

    private func formSectionHeader(_ title: String) -> some View {
        VFormSectionHeader(title)
    }

    private func loadTransactionData(_ vm: TransactionFormViewModel?, transactionID: UUID) async {
        guard let vm = vm else {
            return
        }

        isLoadingData = true
        defer { isLoadingData = false }

        let fetchUseCase = FetchTransactionsUseCase(transactionRepository: dependencies.transactionRepository)
        do {
            if let transaction = try await fetchUseCase.execute(id: transactionID) {
                vm.loadTransaction(transaction)
            } else {
                vm.error = String(localized: "We couldn't find this transaction.")
            }
        } catch {
            vm.error = error.userFacingMessage(
                fallback: String(localized: "We couldn't load this transaction right now.")
            )
        }
    }

    private func loadPickerData() async {
        isLoadingData = true
        defer { isLoadingData = false }

        let fetchAccountsUseCase = FetchAccountsUseCase(accountRepository: dependencies.accountRepository)
        let fetchCategoriesUseCase = FetchCategoriesUseCase(repository: dependencies.categoryRepository)
        let fetchPayeesUseCase = FetchPayeesUseCase(repository: dependencies.payeeRepository)
        var didFailToLoadPickerData = false

        do {
            accounts = try await fetchAccountsUseCase.execute()
        } catch {
            accounts = []
            didFailToLoadPickerData = true
        }

        do {
            categories = try await fetchCategoriesUseCase.executeGrouped()
        } catch {
            categories = ([], [])
            didFailToLoadPickerData = true
        }

        do {
            payees = try await fetchPayeesUseCase.execute()
        } catch {
            payees = []
            didFailToLoadPickerData = true
        }

        if didFailToLoadPickerData {
            vm?.error = String(
                localized: "Some transaction form options couldn't be loaded. Please try again."
            )
        }

        applyDefaultSelectionsIfNeeded()
    }

    private func applyDefaultSelectionsIfNeeded() {
        guard let vm else { return }

        vm.selectDefaultAccountIfNeeded(from: accounts)

        let relevantCategories = vm.type == .income ? categories.income : categories.expense
        if vm.selectedCategoryID == nil, relevantCategories.count == 1, let first = relevantCategories.first {
            vm.selectedCategoryID = first.id
        }
    }

    private func payeeName(for payeeID: UUID?) -> String? {
        guard let payeeID else { return nil }
        return payees.first(where: { $0.id == payeeID })?.name
    }

    /// Refreshes the payee list after inline creation and auto-selects the newly
    /// added payee (the one absent from the list before the add sheet ran), so the
    /// user doesn't have to re-open the picker to pick what they just created.
    private func reloadPayeesSelectingNewest() async {
        let previousIDs = Set(payees.map(\.id))
        let fetchPayeesUseCase = FetchPayeesUseCase(repository: dependencies.payeeRepository)
        guard let refreshed = try? await fetchPayeesUseCase.execute() else { return }
        payees = refreshed
        if let newPayee = refreshed.first(where: { !previousIDs.contains($0.id) }) {
            vm?.selectedPayeeID = newPayee.id
        }
    }

    /// Mirror of `reloadPayeesSelectingNewest` for inline account creation: refresh
    /// the account list and select the just-added account (absent before the sheet),
    /// which also satisfies the required-account rule so Save enables immediately.
    private func reloadAccountsSelectingNewest() async {
        let previousIDs = Set(accounts.map(\.id))
        let fetchAccountsUseCase = FetchAccountsUseCase(accountRepository: dependencies.accountRepository)
        guard let refreshed = try? await fetchAccountsUseCase.execute() else { return }
        accounts = refreshed
        if let newAccount = refreshed.first(where: { !previousIDs.contains($0.id) }) {
            vm?.selectedAccountID = newAccount.id
        }
    }

    private func createViewModel() -> TransactionFormViewModel {
        dependencies.makeTransactionFormViewModel(currencyCode: currencyCode)
    }

    private var transactionErrorBinding: Binding<String?> {
        Binding(
            get: { vm?.error },
            set: { newValue in
                vm?.error = newValue
            }
        )
    }
}

#Preview {
    TransactionFormView()
}
