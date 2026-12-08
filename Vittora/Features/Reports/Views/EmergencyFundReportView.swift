import SwiftUI
import VittoraCore

struct EmergencyFundReportView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(\.currencyCode) private var currencyCode
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var vm: EmergencyFundViewModel?
    @State private var showAddRecurring = false

    var body: some View {
        ScrollView {
            VStack(spacing: VSpacing.sectionSpacing) {
                if let vm {
                    if vm.isLoading && vm.snapshot == nil {
                        ProgressView()
                            .padding(.top, VSpacing.xxxl)
                    } else if let snapshot = vm.snapshot {
                        coverageCard(snapshot)
                        figuresCard(snapshot)
                        if snapshot.shortfallToThreeMonths > 0 {
                            shortfallCard(snapshot)
                        }
                        accountSources(vm)
                        disclaimer
                    } else if vm.error == nil {
                        emptyState
                    }
                }
            }
            .padding(VSpacing.screenPadding)
        }
        // Clearance for the floating tab bar as PADDING, not a painted strip. An
        // opaque safeAreaInset band sat over the last ~72pt of scrolling content,
        // slicing rows mid-glyph and hiding them from view — and the accessibility
        // audit sampled the band under their frames and failed contrast at 1.01:1
        // (#197's defect, still live here until the audit flake was traced to it).
        .safeAreaPadding(.bottom, dynamicTypeSize.isAccessibilitySize ? 140 : 72)
        // iOS 26's default SOFT scroll edge effect fades this screen's content into
        // the navigation bar. Measured on iPhone 16 / iOS 26.5: with the page
        // scrolled to "Contributing Accounts", the coverage card's "3-month target"
        // row sat in the top edge effect and rendered as washed-out grey, while
        // "6-month target" one line below it was crisp black. `.hard` cuts the
        // content at a solid edge instead of fading it — the same fix
        // PaywallView.subscriptionStore uses for its bottom edge — and the row now
        // renders crisp, clipped at the card boundary.
        //
        // This is a legibility fix only. testNewReportsAccessibilityAudit's
        // intermittent "Contrast failed" on this screen (Cash / $222.65, blank
        // element images) was NOT a sampler defect, as this comment used to say:
        // CI's App Screenshot showed the Contributing Accounts rows under an opaque
        // safeAreaInset clearance strip. That strip is now padding (above).
        //
        // `.all` rather than `.top`: pinning both ends means a later layout change
        // cannot reintroduce the fade at the other edge.
        #if !os(visionOS)
        .scrollEdgeEffectStyle(.hard, for: .all)
        #endif
        .background(VColors.groupedBackground)
        .navigationTitle(String(localized: "Emergency Fund"))
        #if os(iOS) || os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            guard vm == nil else { return }
            let model = EmergencyFundViewModel(
                useCase: EmergencyFundUseCase(
                    recurringRuleRepository: dependencies.recurringRuleRepository,
                    categoryRepository: dependencies.categoryRepository,
                    transactionRepository: dependencies.reportingTransactionRepository,
                    accountRepository: dependencies.accountRepository,
                    savingsGoalRepository: dependencies.savingsGoalRepository
                ),
                selectionStore: UserDefaultsEmergencyFundAccountSelectionStore(),
                currencyCode: currencyCode
            )
            vm = model
            await model.load()
        }
        .refreshable {
            await vm?.load()
        }
        .sheet(isPresented: $showAddRecurring) {
            RecurringFormView(onDismiss: {
                showAddRecurring = false
                Task { await vm?.load() }
            })
        }
        .errorAlert(message: errorBinding)
    }

    private func coverageCard(_ snapshot: EmergencyFundSnapshot) -> some View {
        let ringSize: CGFloat = dynamicTypeSize.isAccessibilitySize ? 120 : 210
        let ringLine: CGFloat = dynamicTypeSize.isAccessibilitySize ? 12 : 18
        let markerOffset = ringSize / 2

        return VCard {
            VStack(alignment: .leading, spacing: VSpacing.md) {
                // Status first so XL layout never clips it under the tab bar.
                Text(statusTitle(snapshot.status))
                    .font(VTypography.title3)
                    .foregroundStyle(VColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                ZStack {
                    Circle()
                        .stroke(VColors.progressTrack, lineWidth: ringLine)
                    Circle()
                        .trim(from: 0, to: arcProgress(snapshot.coverageMonths))
                        .stroke(
                            statusColor(snapshot.status),
                            style: StrokeStyle(lineWidth: ringLine, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    // Target markers only at standard sizes — at XL the offsets
                    // sit on the ring edge and the Dynamic Type audit clips them.
                    if !dynamicTypeSize.isAccessibilitySize {
                        Circle()
                            .fill(VColors.textPrimary)
                            .frame(width: 9, height: 9)
                            .offset(y: markerOffset)
                        Circle()
                            .fill(VColors.textPrimary)
                            .frame(width: 9, height: 9)
                            .offset(y: -markerOffset)

                        VStack(spacing: VSpacing.xxs) {
                            Text(snapshot.coverageMonths, format: .number.precision(.fractionLength(1)))
                                .font(VTypography.amountLarge)
                                .amountScaling()
                                .foregroundStyle(VColors.textPrimary)
                            Text(String(localized: "months covered"))
                                .font(VTypography.caption1)
                                .foregroundStyle(VColors.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(width: ringSize, height: ringSize)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(localized: "Emergency fund coverage"))
                .accessibilityIdentifier("emergency-fund-coverage-summary")
                .accessibilityValue(
                    String(
                        localized: "\(snapshot.coverageMonths.formatted(.number.precision(.fractionLength(1)))) months, \(statusTitle(snapshot.status))"
                    )
                )

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: VSpacing.xxs) {
                        Text(snapshot.coverageMonths, format: .number.precision(.fractionLength(1)))
                            .font(VTypography.amountLarge)
                            .amountScaling()
                            .foregroundStyle(VColors.textPrimary)
                        Text(String(localized: "months covered"))
                            .font(VTypography.body)
                            .foregroundStyle(VColors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    VStack(alignment: .leading, spacing: VSpacing.xs) {
                        targetLegendRow(String(localized: "3-month target"), marker: VColors.budgetWarning)
                        targetLegendRow(String(localized: "6-month target"), marker: VColors.budgetSafe)
                    }
                    .font(VTypography.bodyBold)
                    .foregroundStyle(VColors.textPrimary)
                }
            }
        }
    }

    private func figuresCard(_ snapshot: EmergencyFundSnapshot) -> some View {
        VCard {
            VStack(spacing: VSpacing.md) {
                figureRow(
                    title: String(localized: "Current fund"),
                    amount: snapshot.currentFund
                )
                Divider()
                figureRow(
                    title: String(localized: "Monthly essentials"),
                    amount: snapshot.essentialMonthly
                )
                Divider()
                Group {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: VSpacing.xxs) {
                            Text(String(localized: "Baseline"))
                                .foregroundStyle(VColors.textPrimary)
                            Text(baselineLabel(snapshot.baselineSource))
                                .foregroundStyle(VColors.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        HStack(alignment: .firstTextBaseline) {
                            Text(String(localized: "Baseline"))
                                .foregroundStyle(VColors.textPrimary)
                            Spacer()
                            Text(baselineLabel(snapshot.baselineSource))
                                .foregroundStyle(VColors.textPrimary)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
                .font(VTypography.caption1)
            }
        }
    }

    @ViewBuilder
    private func figureRow(title: String, amount: Decimal) -> some View {
        // XL amountScaling in an HStack compresses the title and makes Apple's
        // contrast sampler mis-read the glyph edges; stack instead.
        let formatted = CurrencyFormatter.format(amount, currencyCode: currencyCode)
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: VSpacing.xxs) {
                    Text(title)
                        .font(VTypography.body)
                        .foregroundStyle(VColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(formatted)
                        .font(VTypography.amountMedium)
                        .amountScaling()
                        .foregroundStyle(VColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                        .font(VTypography.body)
                        .foregroundStyle(VColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: VSpacing.sm)
                    Text(formatted)
                        .font(VTypography.amountMedium)
                        .amountScaling()
                        .foregroundStyle(VColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(formatted)
    }

    private func shortfallCard(_ snapshot: EmergencyFundSnapshot) -> some View {
        VCard {
            HStack(spacing: VSpacing.md) {
                Image(systemName: "arrow.up.right.circle.fill")
                    .font(.title2)
                    .foregroundStyle(VColors.textPrimary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: VSpacing.xxs) {
                    Text(String(localized: "To reach 3 months"))
                        .font(VTypography.caption1)
                        .foregroundStyle(VColors.textPrimary)
                    Text(CurrencyFormatter.format(snapshot.shortfallToThreeMonths, currencyCode: currencyCode))
                        .font(VTypography.amountMedium)
                        .amountScaling()
                        .foregroundStyle(VColors.textPrimary)
                }
                Spacer()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "Shortfall to reach three months"))
        .accessibilityValue(
            CurrencyFormatter.format(snapshot.shortfallToThreeMonths, currencyCode: currencyCode)
        )
    }

    private func accountSources(_ vm: EmergencyFundViewModel) -> some View {
        VStack(alignment: .leading, spacing: VSpacing.sm) {
            Text(String(localized: "Contributing Accounts"))
                .font(VTypography.calloutBold)
                .foregroundStyle(VColors.textPrimary)
            Text(String(localized: "Choose accounts whose full balance should count toward this fund."))
                .font(VTypography.caption1)
                .foregroundStyle(VColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            VCard {
                VStack(spacing: 0) {
                    if vm.accounts.isEmpty {
                        Text(String(localized: "No eligible asset accounts"))
                            .foregroundStyle(VColors.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        ForEach(vm.accounts) { account in
                            Button {
                                Task {
                                    await vm.setAccount(
                                        account.id,
                                        selected: !vm.selectedAccountIDs.contains(account.id)
                                    )
                                }
                            } label: {
                                Group {
                                    if dynamicTypeSize.isAccessibilitySize {
                                        VStack(alignment: .leading, spacing: VSpacing.xxs) {
                                            Label(account.name, systemImage: account.icon)
                                                .foregroundStyle(VColors.textPrimary)
                                                .fixedSize(horizontal: false, vertical: true)
                                            HStack {
                                                Text(CurrencyFormatter.format(account.balance, currencyCode: account.currencyCode))
                                                    .foregroundStyle(VColors.textPrimary)
                                                Spacer()
                                                Image(systemName: vm.selectedAccountIDs.contains(account.id)
                                                      ? "checkmark.circle.fill" : "circle")
                                                    .foregroundStyle(VColors.textPrimary)
                                            }
                                        }
                                    } else {
                                        HStack {
                                            Label(account.name, systemImage: account.icon)
                                                .foregroundStyle(VColors.textPrimary)
                                            Spacer()
                                            Text(CurrencyFormatter.format(account.balance, currencyCode: account.currencyCode))
                                                .foregroundStyle(VColors.textPrimary)
                                            Image(systemName: vm.selectedAccountIDs.contains(account.id)
                                                  ? "checkmark.circle.fill" : "circle")
                                                .foregroundStyle(vm.selectedAccountIDs.contains(account.id)
                                                                 ? VColors.primary : VColors.textTertiary)
                                        }
                                    }
                                }
                                .padding(.vertical, VSpacing.sm)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(account.name)
                            .accessibilityValue(
                                vm.selectedAccountIDs.contains(account.id)
                                ? String(
                                    localized: "\(CurrencyFormatter.format(account.balance, currencyCode: account.currencyCode)), selected"
                                )
                                : String(
                                    localized: "\(CurrencyFormatter.format(account.balance, currencyCode: account.currencyCode)), not selected"
                                )
                            )
                            if account.id != vm.accounts.last?.id {
                                Divider()
                            }
                        }
                    }
                }
            }
        }
    }

    private var disclaimer: some View {
        Label(
            String(localized: "Three to six months is a general guideline, not personalized financial advice."),
            systemImage: "info.circle"
        )
        .font(VTypography.caption1)
        .foregroundStyle(VColors.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func targetLegendRow(_ title: String, marker: Color = VColors.textPrimary) -> some View {
        HStack(spacing: VSpacing.sm) {
            Circle()
                .fill(marker)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)
            Text(title)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var emptyState: some View {
        VEmptyState(
            icon: "shield.lefthalf.filled",
            title: String(localized: "No Essentials Baseline Yet"),
            subtitle: String(localized: "Add recurring essential expenses or classify expense categories as Needs to calculate your coverage."),
            actionLabel: String(localized: "Add Recurring Expense"),
            action: { showAddRecurring = true }
        )
        .frame(maxWidth: .infinity)
        // Centre in the viewport, not pushed down from the top. This sits in a
        // ScrollView, so maxHeight: .infinity alone does nothing — the content
        // has to fill the scroll container's height first for the empty state
        // to have anything to centre within.
        .containerRelativeFrame(.vertical, alignment: .center)
    }

    private func arcProgress(_ coverage: Decimal) -> CGFloat {
        CGFloat(min(1, max(0, (coverage as NSDecimalNumber).doubleValue / 6)))
    }

    private func statusTitle(_ status: EmergencyFundStatus) -> String {
        switch status {
        case .buildUp: String(localized: "Build up your buffer")
        case .onTrack: String(localized: "On track")
        case .comfortable: String(localized: "Comfortable buffer")
        }
    }

    private func statusColor(_ status: EmergencyFundStatus) -> Color {
        switch status {
        case .buildUp: VColors.warning
        case .onTrack: VColors.savings
        case .comfortable: VColors.primary
        }
    }

    private func baselineLabel(_ source: EmergencyFundBaselineSource) -> String {
        switch source {
        case .recurringRules:
            String(localized: "Recurring essentials")
        case .spendingHistory(let monthCount):
            String(localized: "\(monthCount) months of available history")
        }
    }

    private var errorBinding: Binding<String?> {
        Binding(
            get: { vm?.error },
            set: { vm?.error = $0 }
        )
    }
}

#Preview {
    NavigationStack {
        EmergencyFundReportView()
    }
}
