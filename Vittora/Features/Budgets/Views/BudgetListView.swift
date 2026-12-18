import SwiftUI
import VittoraCore

struct BudgetListView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dependencies) var dependencies
    @Environment(\.currencyCode) private var currencyCode
    @State private var viewModel: BudgetListViewModel?
    @State private var showAddBudget = false
    @State private var showAssignMoney = false

    /// Set by `--ui-test-present=assign-money`, which only the screenshot scripts
    /// pass: the Mac capture cannot click, so the sheet has to open itself.
    private static let presentsAssignMoneyForCapture = ProcessInfo.processInfo.arguments
        .contains("--ui-test-present=assign-money")
    @State private var navigateDestination: NavigationDestination?
    /// Set by either delete path; the confirmation reads it. Deleting a budget
    /// discards its configuration and progress with no undo, and every other
    /// destructive action in the app asks first.
    @State private var budgetToDelete: BudgetEntity?

    var body: some View {
        ZStack {
            if let viewModel = viewModel, !viewModel.hasAnyBudgets && !viewModel.isLoading {
                VEmptyState(
                    icon: "target",
                    title: String(localized: "No Budgets Yet"),
                    subtitle: String(localized: "Create your first budget to track spending"),
                    // Centred action, matching Transactions, Debt, Splits and
                    // Recurring. Without it this screen's only way in was the
                    // small "+" in the corner.
                    actionLabel: String(localized: "Create Budget"),
                    action: { showAddBudget = true }
                )
                .accessibilityIdentifier("budget-empty-state")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // The empty branch renders outside the List, so it does not
                // inherit the grouped page colour the populated state has.
                .background(VColors.groupedBackground)
            } else {
                List {
                    Group {
                        if let viewModel = viewModel, let warning = viewModel.duplicateCategoryWarning {
                            Section {
                                HStack(spacing: VSpacing.sm) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(VColors.warning)
                                        .accessibilityHidden(true)
                                    Text(warning)
                                        .font(VTypography.caption1)
                                        .foregroundStyle(VColors.textPrimary)
                                }
                                .accessibilityIdentifier("budget-duplicate-warning")
                                .listRowBackground(VColors.secondaryGroupedBackground)
                            }
                        }

                        // Overview card
                        if let viewModel = viewModel {
                            Section {
                                BudgetOverviewCard(
                                    spent: viewModel.overallSpent,
                                    budget: viewModel.overallBudget,
                                    progress: viewModel.overallProgress,
                                    currencyCode: currencyCode
                                )
                                .listRowInsets(EdgeInsets())
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                        }

                        // Period selector
                        if let viewModel = viewModel {
                            Section {
                                PeriodSelectorView(selectedPeriod: Bindable(viewModel).selectedPeriod)
                                    // Not a card of its own, so it needs the card
                                    // colour explicitly now the list background is
                                    // hidden — otherwise it renders on bare page grey.
                                    .listRowBackground(VColors.secondaryGroupedBackground)
                                    .onChange(of: viewModel.selectedPeriod) { _, _ in
                                        Task {
                                            await viewModel.loadBudgets()
                                        }
                                    }
                            }
                        }

                        // Budget list
                        if let viewModel = viewModel {
                            ForEach(viewModel.budgets) { budget in
                                // Destination form, not NavigationLink(value:).
                                // Inside a List on macOS a value-based link only
                                // selects the row — it never activates, so clicking
                                // a budget did nothing (verified in the running Mac
                                // app: the row took a focus ring, and Return did not
                                // fire it either). The same link outside a List, in
                                // Reports, pushes fine. Routing still goes through
                                // NavigationDestinationView so it cannot drift from
                                // the shared .navigationDestination handler.
                                NavigationLink {
                                    NavigationDestinationView(
                                        destination: .budgetDetail(id: budget.id)
                                    )
                                } label: {
                                    // No `progress:` parameter. BudgetProgress is
                                    // not Equatable and the view never read it —
                                    // every figure comes from `budget` — so it only
                                    // served to muddy SwiftUI's view comparison
                                    // while this row went stale after a new expense.
                                    BudgetCardView(
                                        budget: budget,
                                        category: budget.categoryID.flatMap { viewModel.categoriesByID[$0] }
                                    )
                                }
                                // Hide the system disclosure chevron. The row's
                                // label is a full-bleed card, so the chevron
                                // rendered OUTSIDE it: the card lost width on the
                                // right, its corner radius sat inboard of the
                                // chevron, and the whole row read as clipped.
                                // Same treatment as Settings, Accounts and
                                // Categories, which are all card-in-a-row lists.
                                .navigationLinkIndicatorVisibility(.hidden)
                                // Static, not per-id: the delete test needs to
                                // reach a row it created without knowing its UUID.
                                .accessibilityIdentifier("budget-row")
                                // listRow* belongs on the ROW, not inside the
                                // NavigationLink's label. Applied to the label it
                                // styles the wrong node and muddles List's row
                                // diffing — this row kept rendering a stale
                                // `spent` after a new expense while the header,
                                // assigned in the same loadBudgets() call, moved.
                                // Vertical inset, not listRowSpacing: that reads
                                // better but is unavailable on macOS. These rows are
                                // one implicit section and insetGrouped spaces
                                // sections rather than rows within one, so with zero
                                // insets consecutive cards butted together and read
                                // as a single block. Leading/trailing stay 0 so the
                                // card still runs to the section's own margins.
                                .listRowInsets(EdgeInsets(
                                    top: VSpacing.xxs,
                                    leading: 0,
                                    bottom: VSpacing.xxs,
                                    trailing: 0
                                ))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .contextMenu {
                                    NavigationLink(value: NavigationDestination.budgetDetail(id: budget.id)) {
                                        Label(String(localized: "Edit"), systemImage: "pencil")
                                    }
                                    Button(role: .destructive) {
                                        budgetToDelete = budget
                                    } label: {
                                        Label(String(localized: "Delete"), systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        budgetToDelete = budget
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                        // role: .destructive alone is not enough — the NavigationStack tint in
                                        // AppTabView.contentStack repaints swipe actions, so the red is explicit.
                                        .tint(.red)
                                }
                            }
                        }

                        // No budgets for the selected period (others exist) — keep the
                        // selector visible so the user isn't stranded on an empty tab.
                        if let viewModel = viewModel, viewModel.budgets.isEmpty && !viewModel.isLoading {
                            Section {
                                Text(String(localized: "No budgets for this period"))
                                    .font(VTypography.subheadline)
                                    .foregroundColor(VColors.textSecondary)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, VSpacing.xl)
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                    .accessibilityIdentifier("budget-period-empty-state")
                            }
                        }
                    }
                    .vListContentTint()
                }
                .vListSelectionTint()
                #if os(iOS) || os(visionOS)
                .listStyle(.insetGrouped)
                #else
                .listStyle(.inset)
                #endif
                .alert(
                    String(localized: "Delete this budget?"),
                    isPresented: Binding(
                        get: { budgetToDelete != nil },
                        set: { if !$0 { budgetToDelete = nil } }
                    )
                ) {
                    Button(String(localized: "Delete"), role: .destructive) {
                        guard let budget = budgetToDelete, let viewModel else { return }
                        budgetToDelete = nil
                        Task {
                            await viewModel.deleteBudget(id: budget.id)
                            appState.notifyChanged(.budgets)
                        }
                    }
                    Button(String(localized: "Cancel"), role: .cancel) { budgetToDelete = nil }
                } message: {
                    if let budget = budgetToDelete {
                        Text(String(localized: "\(CurrencyFormatter.format(budget.amount, currencyCode: currencyCode)) budget will be removed permanently. This cannot be undone."))
                    }
                }
                // Every row here is a card that paints itself, so the list's
                // own background only gets in the way — and on macOS 26 it is
                // #FFFFFF, the same colour as those cards, which flattened the
                // whole screen into one white field.
                //
                // Scoped to this screen deliberately. Applied at the navigation
                // root it also stripped the background from rows that rely on
                // the platform default, turning the Transactions rows grey.
                .groupedPageBackground()
            }
        }
        .navigationTitle(String(localized: "Budgets"))
        .toolbar {
            // M3.4: shared budgets live beside personal ones.
            ToolbarItem(placement: .primaryAction) {
                NavigationLink {
                    HouseholdView()
                } label: {
                    Label(String(localized: "Household"), systemImage: "person.2")
                }
                .accessibilityIdentifier("budget-household-button")
                .accessibilityLabel(String(localized: "Household"))
                .accessibilityHint(String(localized: "Opens shared household budgets"))
            }
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showAssignMoney = true }) {
                    Label(String(localized: "Assign Money"), systemImage: "square.split.2x2")
                }
                .accessibilityIdentifier("budget-assign-money-button")
                .accessibilityHint(String(localized: "Spreads this month's income across categories"))
            }
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showAddBudget = true }) {
                    Label(String(localized: "Add budget"), systemImage: "plus")
                }
                .accessibilityIdentifier("budget-add-button")
                .accessibilityLabel(String(localized: "Add budget"))
                .accessibilityHint(String(localized: "Opens the budget form"))
            }
        }
        .sheet(isPresented: $showAssignMoney, onDismiss: {
            Task { await viewModel?.loadBudgets() }
        }) {
            // Page-sized: a list of categories, each with an amount field, is
            // cramped in the default form sheet on iPad and Mac.
            AssignMoneyView()
                .presentationSizing(.page)
        }
        .sheet(isPresented: $showAddBudget, onDismiss: {
            guard let viewModel else { return }
            Task {
                await viewModel.loadBudgets()
            }
        }) {
            BudgetFormView(isPresented: $showAddBudget)
        }
        .task {
            if viewModel == nil {
                viewModel = dependencies.makeBudgetListViewModel()
            }

            if let viewModel = viewModel {
                await viewModel.loadBudgets()
            }
        }
        // onChange, not .task(id:). A .task(id:) attached to a tab that is not
        // frontmost did not restart when the version changed: adding an expense
        // from the Transactions tab left this screen's rows stale until the app
        // was relaunched — not even a tab switch corrected it.
        .onChange(of: appState.refreshVersion(for: .budgets)) { _, _ in
            Task { await viewModel?.loadBudgets() }
            // After the seed's change notice, so the plan is built from its data.
            if Self.presentsAssignMoneyForCapture { showAssignMoney = true }
        }
        .task(id: appState.pendingBudgetDetailID) {
            guard let id = appState.pendingBudgetDetailID else { return }
            appState.clearPendingBudgetDetailID()
            if viewModel?.budgets.contains(where: { $0.id == id }) == true {
                navigateDestination = .budgetDetail(id: id)
                return
            }
            guard (try? await dependencies.budgetRepository.fetchByID(id)) != nil else {
                return
            }
            navigateDestination = .budgetDetail(id: id)
        }
        .navigationDestination(item: $navigateDestination) { dest in
            NavigationDestinationView(destination: dest)
        }
        .accessibilityIdentifier("budget-list-root")
    }
}

#Preview {
    NavigationStack {
        BudgetListView()
            .withNavigationDestinations()
    }
    .environment(\.dependencies, DependencyContainer.preview())
}
