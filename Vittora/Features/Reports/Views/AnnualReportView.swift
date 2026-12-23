import SwiftUI
import Charts
import VittoraCore

struct AnnualReportView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(\.currencyCode) private var currencyCode
    @State private var vm: MonthlyOverviewViewModel?
    @State private var selectedYear: Int = Calendar.current.component(.year, from: .now)

    private var currentYear: Int { Calendar.current.component(.year, from: .now) }
    private let availableYears: [Int] = {
        let year = Calendar.current.component(.year, from: .now)
        return [year - 2, year - 1, year]
    }()

    var body: some View {
        VStack(spacing: VSpacing.sectionSpacing) {
            // Pinned above the scroll container, not inside it. The empty state
            // centres in the space the picker leaves, and it can only measure
            // that space if the picker is not part of the scrolled content.
            yearPicker
                .padding(.horizontal, VSpacing.screenPadding)
                .padding(.top, VSpacing.screenPadding)

            if let vm {
                if vm.isLoading {
                    ProgressView().tint(VColors.primary)
                        .frame(maxHeight: .infinity)
                } else if hasReportData(vm) {
                    ScrollView {
                        VStack(spacing: VSpacing.sectionSpacing) {
                            annualSummaryCard(vm)
                            annualChart(vm)
                            monthBreakdownList(vm)
                        }
                        .padding(.horizontal, VSpacing.screenPadding)
                        .padding(.bottom, VSpacing.screenPadding)
                    }
                } else {
                    emptyState
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(VColors.groupedBackground)
        .navigationTitle(String(localized: "Annual Summary"))
        #if os(iOS) || os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if let vm, hasReportData(vm) {
                    ReportPDFShareLink(
                        fileName: "annual-summary-\(selectedYear)",
                        contentVersion: annualReportContentVersion(vm),
                        isEnabled: !vm.isLoading
                    ) {
                        try ReportPDFRenderer.export(
                            pages: MonthlyReportPDFDocument.pages(
                                reportTitle: String(localized: "Annual Summary"),
                                period: String(localized: "Year \(String(selectedYear))"),
                                monthlyData: vm.monthlyData,
                                currencyCode: currencyCode,
                                totalIncome: vm.totalIncome,
                                totalExpense: vm.totalExpense,
                                netSavings: vm.netSavings
                            ),
                            fileName: "annual-summary-\(selectedYear)"
                        )
                    }
                }
            }
        }
        .task {
            await loadData()
        }
        .onChange(of: selectedYear) { _, _ in
            Task { await loadData() }
        }
        .errorAlert(message: annualReportErrorBinding)
    }

    // MARK: - Year Picker

    private var yearPicker: some View {
        Picker(String(localized: "Year"), selection: $selectedYear) {
            ForEach(availableYears, id: \.self) { year in
                Text(verbatim: "\(year)").tag(year)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(String(localized: "Select year"))
    }

    // MARK: - Annual Summary

    private func annualSummaryCard(_ vm: MonthlyOverviewViewModel) -> some View {
        let net = vm.netSavings
        return VCard {
            HStack(spacing: VSpacing.xl) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "Income"))
                        .font(VTypography.caption1)
                        .foregroundStyle(VColors.textSecondary)
                    VAmountText(income: vm.totalIncome, size: .body)
                }
                Spacer()
                VStack(alignment: .center, spacing: 4) {
                    Text(String(localized: "Net"))
                        .font(VTypography.caption1)
                        .foregroundStyle(VColors.textSecondary)
                    Text(net >= 0
                         ? net.formatted(.currency(code: currencyCode))
                         : "-\(abs(net).formatted(.currency(code: currencyCode)))")
                        .font(VTypography.bodyBold)
                        .foregroundStyle(net >= 0 ? VColors.income : VColors.expense)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(String(localized: "Expenses"))
                        .font(VTypography.caption1)
                        .foregroundStyle(VColors.textSecondary)
                    VAmountText(expense: vm.totalExpense, size: .body)
                }
            }
        }
    }

    // MARK: - Annual Bar Chart

    private func annualChart(_ vm: MonthlyOverviewViewModel) -> some View {
        VCard {
            VStack(alignment: .leading, spacing: VSpacing.md) {
                Text(String(localized: "Income vs Expenses"))
                    .font(VTypography.subheadline)
                    .foregroundStyle(VColors.textSecondary)

                // `position(by:)`, not `offset(x:)`. Swift Charts STACKS marks
                // that share an x value, and an offset only slides the stack
                // sideways afterwards — so the expense bar was drawn starting
                // at the income value instead of at zero. September read as a
                // bar from 6,400 to 9,350 rather than 0 to 2,950, which makes
                // expenses look several times larger than they are.
                //
                // This is the pattern IncomeExpenseBarChart already uses, which
                // is why the Monthly Overview chart was right and this one was
                // not.
                Chart {
                    ForEach(vm.monthlyData) { data in
                        BarMark(
                            x: .value("Month", data.month, unit: .month),
                            y: .value(String(localized: "Income"), data.income),
                            width: .ratio(0.4)
                        )
                        .foregroundStyle(VColors.income)
                        .position(by: .value(String(localized: "Type"), String(localized: "Income")))

                        BarMark(
                            x: .value("Month", data.month, unit: .month),
                            y: .value(String(localized: "Expense"), data.expense),
                            width: .ratio(0.4)
                        )
                        .foregroundStyle(VColors.expense)
                        .position(by: .value(String(localized: "Type"), String(localized: "Expense")))
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month)) { value in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.narrow))
                    }
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .accessibilityChartDescriptor(
                    MonthlyIncomeExpenseChartDescriptor(
                        data: vm.monthlyData,
                        currencyCode: currencyCode
                    )
                )
                .frame(height: 200)

                HStack(spacing: VSpacing.lg) {
                    Label(String(localized: "Income"), systemImage: "square.fill")
                        .foregroundStyle(VColors.income)
                        .font(VTypography.caption1)
                    Label(String(localized: "Expenses"), systemImage: "square.fill")
                        .foregroundStyle(VColors.expense)
                        .font(VTypography.caption1)
                }
            }
        }
    }

    // MARK: - Month-by-Month List

    private func monthBreakdownList(_ vm: MonthlyOverviewViewModel) -> some View {
        VStack(alignment: .leading, spacing: VSpacing.sm) {
            Text(String(localized: "Monthly Breakdown"))
                .font(VTypography.subheadline)
                .foregroundStyle(VColors.textSecondary)

            // Months that haven't started yet have nothing to break down; for the
            // current year they listed as a column of $0.00 rows above today.
            VStack(alignment: .leading, spacing: VSpacing.sm) {
                ForEach(vm.monthlyData.filter { $0.month <= .now }.reversed()) { data in
                    HStack {
                        Text(data.month.formatted(.dateTime.month(.wide)))
                            .font(VTypography.body)
                            .foregroundStyle(VColors.textPrimary)
                            .frame(width: 90, alignment: .leading)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            HStack(spacing: 4) {
                                Text(data.income.formatted(.currency(code: currencyCode)))
                                    .font(VTypography.caption1)
                                    .foregroundStyle(VColors.income)
                            }
                            HStack(spacing: 4) {
                                Text(data.expense.formatted(.currency(code: currencyCode)))
                                    .font(VTypography.caption1)
                                    .foregroundStyle(VColors.expense)
                            }
                        }
                        Spacer()
                        let net = data.net
                        Text(net >= 0
                             ? "+\(net.formatted(.currency(code: currencyCode)))"
                             : "-\(abs(net).formatted(.currency(code: currencyCode)))")
                            .font(VTypography.caption1.bold())
                            .foregroundStyle(net >= 0 ? VColors.income : VColors.expense)
                            .frame(width: 90, alignment: .trailing)
                    }
                    .padding(.vertical, 6)
                    Divider()
                }
            }
            .vCardOnGlass()
        }
    }

    // MARK: - Helpers

    private func loadData() async {
        if vm == nil {
            let useCase = MonthlyOverviewUseCase(transactionRepository: dependencies.reportingTransactionRepository)
            vm = MonthlyOverviewViewModel(useCase: useCase)
        }
        await vm?.load(year: selectedYear)
    }

    private func hasReportData(_ vm: MonthlyOverviewViewModel) -> Bool {
        vm.monthlyData.contains { $0.income != 0 || $0.expense != 0 }
    }

    private func annualReportContentVersion(_ vm: MonthlyOverviewViewModel) -> String {
        let monthKeys = vm.monthlyData
            .map { String($0.month.timeIntervalSince1970) }
            .joined(separator: ",")
        return "annual|\(selectedYear)|\(vm.totalIncome)|\(vm.totalExpense)|\(vm.netSavings)|\(monthKeys)"
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(String(localized: "No annual data yet"), systemImage: "calendar")
        } description: {
            // String(selectedYear), not the Int: interpolating an Int applies the
            // locale's grouping separator and rendered "Transactions in 2,025".
            Text(String(localized: "Transactions in \(String(selectedYear)) will appear here once you add them."))
        }
        .padding(.horizontal, VSpacing.xxxl)
        .frame(maxHeight: .infinity)
    }

    private var annualReportErrorBinding: Binding<String?> {
        Binding(
            get: { vm?.error },
            set: { newValue in
                vm?.error = newValue
            }
        )
    }
}

#Preview {
    NavigationStack {
        AnnualReportView()
    }
}
