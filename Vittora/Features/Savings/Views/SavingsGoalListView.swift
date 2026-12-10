import SwiftUI
import VittoraCore

struct SavingsGoalListView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dependencies) private var dependencies
    @Environment(\.currencyCode) private var currencyCode
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var vm: SavingsGoalListViewModel?
    @State private var showAddGoal = false
    @State private var selectedGoalID: UUID?
    /// Staged by either delete path so the confirmation can name the goal.
    /// A goal carries its contribution history, and deleting one was the last
    /// destructive action in the app that happened on a single click.
    @State private var goalToDelete: SavingsGoalEntity?

    var body: some View {
        ZStack {
            if let vm {
                if vm.isLoading && vm.goals.isEmpty {
                    ProgressView().tint(VColors.primary)
                } else if vm.goals.isEmpty {
                    emptyState
                } else {
                    listContent(vm)
                }
            }
        }
        // Fill first, then paint — a ZStack sizes to its child, so the page
        // colour would only cover the empty/loading state's own height and
        // leave the system default white above and below it.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(VColors.groupedBackground)
        .navigationTitle(String(localized: "Savings Goals"))
        .alert(
            String(localized: "Delete this goal?"),
            isPresented: Binding(
                get: { goalToDelete != nil },
                set: { if !$0 { goalToDelete = nil } }
            )
        ) {
            Button(String(localized: "Delete"), role: .destructive) {
                guard let goal = goalToDelete, let vm else { return }
                goalToDelete = nil
                Task {
                    await vm.delete(id: goal.id)
                    appState.notifyChanged(.savings)
                }
            }
            Button(String(localized: "Cancel"), role: .cancel) { goalToDelete = nil }
        } message: {
            if let goal = goalToDelete {
                Text(String(localized: "\(goal.name) and its saved progress will be removed permanently. This cannot be undone."))
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAddGoal = true } label: {
                    Label(String(localized: "Add savings goal"), systemImage: "plus")
                }
                .accessibilityLabel(String(localized: "Add savings goal"))
                .accessibilityHint(String(localized: "Opens the savings goal form"))
                .accessibilityIdentifier("savings-add-button")
            }
            #if os(visionOS)
            ToolbarItem(placement: .secondaryAction) { EnterPlanningSpaceButton() }
            #endif
        }
        .navigationDestination(item: $selectedGoalID) { id in
            if let goal = vm?.goals.first(where: { $0.id == id }) {
                SavingsGoalDetailView(initialGoal: goal, currencyCode: currencyCode)
            }
        }
        .task {
            if vm == nil {
                vm = dependencies.makeSavingsGoalListViewModel()
                await vm?.load()
            }
        }
        .task(id: appState.refreshVersion(for: .savings)) {
            guard vm != nil, appState.refreshVersion(for: .savings) > 0 else { return }
            await vm?.load()
        }
        .sheet(isPresented: $showAddGoal) {
            SavingsGoalFormView {
                Task { await vm?.load() }
            }
        }
        .refreshable {
            await vm?.load()
        }
        .alert(String(localized: "Error"), isPresented: Binding(
            get: { vm?.error != nil },
            set: { if !$0 { vm?.error = nil } }
        )) {
            Button(String(localized: "OK")) { vm?.error = nil }
        } message: {
            Text(vm?.error ?? "")
        }
    }

    // MARK: - List Content

    @ViewBuilder
    private func listContent(_ vm: SavingsGoalListViewModel) -> some View {
        ScrollView {
            VStack(spacing: VSpacing.sectionSpacing) {
                // Summary header
                if let summary = vm.summary, summary.totalGoals > 0 {
                    summaryHeader(summary)
                }

                // Overdue banner
                if !vm.overdueGoals.isEmpty {
                    HStack(spacing: VSpacing.sm) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.white)
                            .accessibilityHidden(true)
                        Text(String(localized: "\(vm.overdueGoals.count) goals past deadline"))
                            .font(VTypography.caption1.bold())
                            .foregroundStyle(.white)
                        Spacer()
                    }
                    .padding(VSpacing.md)
                    .background(VColors.expense)
                    .cornerRadius(VSpacing.cornerRadiusMD)
                }

                // Sinking funds (M2.5.5). Above the goals deliberately: an
                // over-allocated account invalidates the progress shown below
                // it, so the warning has to be seen first.
                SinkingFundsSection(allocations: vm.allocations)

                // Active goals
                if !vm.activeGoals.isEmpty {
                    goalSection(title: String(localized: "Active"), goals: vm.activeGoals, vm: vm)
                }

                // Achieved goals
                if !vm.achievedGoals.isEmpty {
                    goalSection(title: String(localized: "Achieved 🎉"), goals: vm.achievedGoals, vm: vm)
                }
            }
            .padding(VSpacing.screenPadding)
        }
        // Clearance for the floating tab bar as PADDING, not a painted strip. An
        // opaque safeAreaInset band sat over the last ~72pt of scrolling content,
        // slicing rows mid-glyph and hiding them from view — and the accessibility
        // audit sampled the band under their frames and failed contrast at 1.01:1
        // (#197's defect, still live here until the audit flake was traced to it).
        .safeAreaPadding(.bottom, 72)
    }

    private func summaryHeader(_ summary: GoalProgressSummary) -> some View {
        // Fills the width like the goal list below it. Without this the card
        // sized to its own content and floated as a narrow centred island.
        VCard {
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: VSpacing.md))
                : AnyLayout(HStackLayout(spacing: VSpacing.lg))
            layout {
                SavingsProgressRingView(
                    progress: summary.overallProgressFraction,
                    // Brand colour, not a goal colour: this ring aggregates
                    // every goal, so no single one owns it.
                    color: VColors.primary,
                    size: 56,
                    lineWidth: 6
                )
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "Overall Progress"))
                        .font(VTypography.subheadline)
                        .foregroundStyle(VColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 4) {
                            summaryAmounts(summary)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            summaryAmounts(summary)
                        }
                    }
                    Text(String(localized: "\(summary.activeGoals) active · \(summary.achievedGoals) achieved"))
                        .font(VTypography.caption2)
                        .foregroundStyle(VColors.textPrimary)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Overall savings progress"))
        .accessibilityValue(
            String(
                localized: "\(summary.totalSavedAmount.formatted(.currency(code: currencyCode))) saved of \(summary.totalTargetAmount.formatted(.currency(code: currencyCode))), \(summary.activeGoals) active, \(summary.achievedGoals) achieved"
            )
        )
    }

    @ViewBuilder
    private func summaryAmounts(_ summary: GoalProgressSummary) -> some View {
        Text(summary.totalSavedAmount.formatted(.currency(code: currencyCode)))
            .font(VTypography.bodyBold)
            .foregroundStyle(VColors.textPrimary)
        Text(String(localized: "of"))
            .font(VTypography.caption1)
            .foregroundStyle(VColors.textPrimary)
        Text(summary.totalTargetAmount.formatted(.currency(code: currencyCode)))
            .font(VTypography.caption1)
            .foregroundStyle(VColors.textPrimary)
    }

    private func goalSection(title: String, goals: [SavingsGoalEntity], vm: SavingsGoalListViewModel) -> some View {
        VStack(alignment: .leading, spacing: VSpacing.md) {
            Text(title)
                .font(VTypography.subheadline)
                .foregroundStyle(VColors.textPrimary)

            ForEach(goals) { goal in
                Button { selectedGoalID = goal.id } label: {
                    SavingsGoalCardView(goal: goal, currencyCode: currencyCode)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button {
                        selectedGoalID = goal.id
                    } label: {
                        Label(String(localized: "Edit"), systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        goalToDelete = goal
                    } label: {
                        Label(String(localized: "Delete"), systemImage: "trash")
                    }
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        goalToDelete = goal
                    } label: {
                        Label(String(localized: "Delete"), systemImage: "trash")
                    }
                        // role: .destructive alone is not enough — the NavigationStack tint in
                        // AppTabView.contentStack repaints swipe actions, so the red is explicit.
                        .tint(.red)
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: VSpacing.lg) {
            Image(systemName: "star.circle.fill")
                .font(.system(size: 48))
                .foregroundStyle(VColors.textTertiary)
                .accessibilityHidden(true)
            Text(String(localized: "No savings goals"))
                .font(VTypography.bodyBold)
                .foregroundStyle(VColors.textPrimary)
            Text(String(localized: "Create a goal and track your progress toward financial milestones"))
                .font(VTypography.caption1)
                .foregroundStyle(VColors.textSecondary)
                .multilineTextAlignment(.center)
            Button(String(localized: "Create Goal")) { showAddGoal = true }
                .buttonStyle(.borderedProminent)
                .tint(VColors.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(VSpacing.xxxl)
    }
}

#Preview {
    NavigationStack {
        SavingsGoalListView()
    }
}
