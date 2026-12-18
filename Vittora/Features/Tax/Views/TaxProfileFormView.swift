import SwiftUI
import VittoraCore

struct TaxProfileFormView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var vm: TaxProfileFormViewModel?

    let existingProfile: TaxProfile?
    let onSaved: () -> Void

    init(existingProfile: TaxProfile? = nil, onSaved: @escaping () -> Void) {
        self.existingProfile = existingProfile
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Group {
                if let vm {
                    formContent(vm)
                } else {
                    ProgressView().tint(VColors.primary)
                }
            }
            .navigationTitle(String(localized: "Tax Profile"))
            #if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                    .vDialogCancelButton()
                }
                .vDialogToolbarItem()
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Save")) {
                        Task {
                            guard let vm else { return }
                            do {
                                try await vm.save()
                                onSaved()
                                dismiss()
                            } catch {
                                if vm.error == nil {
                                    vm.error = error.userFacingMessage(
                                        fallback: String(localized: "We couldn't save this tax profile right now.")
                                    )
                                }
                            }
                        }
                    }
                    .disabled(!(vm?.canSave ?? false) || (vm?.isSaving ?? false))
                    .vDialogConfirmButton()
                }
                .vDialogToolbarItem()
            }
        }
        .task {
            guard vm == nil else { return }
            let saveUseCase = SaveTaxProfileUseCase(taxProfileRepository: dependencies.taxProfileRepository)
            let estimateUseCase = EstimateTaxUseCase()
            let newVM = TaxProfileFormViewModel(
                saveUseCase: saveUseCase,
                estimateUseCase: estimateUseCase,
                compareUseCase: CompareTaxRegimesUseCase()
            )
            vm = newVM
            if let profile = existingProfile {
                newVM.populate(from: profile)
            }
        }
        .onChange(of: vm?.error) { _, newValue in
            if let msg = newValue {
                AccessibilityNotification.Announcement(AttributedString(msg)).post()
            }
        }
    }

    @ViewBuilder
    private func formContent(_ vm: TaxProfileFormViewModel) -> some View {
        @Bindable var bindableVM = vm
        Form {
            Group {
                // Country
                Section(header: VFormSectionHeader(String(localized: "Country"))) {
                    Picker(String(localized: "Country"), selection: Bindable(vm).country) {
                        ForEach(TaxCountry.allCases, id: \.self) { c in
                            Text(c.displayName).tag(c)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .accessibilityLabel(String(localized: "Country"))
                    .onChange(of: vm.country) { _, _ in
                        vm.financialYear = vm.country.defaultFinancialYear
                        vm.recalculateLive()
                    }
                }

                // Income
                Section(header: VFormSectionHeader(String(localized: "Annual Income"))) {
                    HStack {
                        TextField(String(localized: "0"), text: Bindable(vm).incomeString, prompt: Text(String(localized: "0")).foregroundStyle(VColors.placeholderText))
                            .vFormField()
                            #if os(iOS) || os(visionOS)
                            .keyboardType(.numberPad)
                            .textContentType(nil)
                            #endif
                            .accessibilityLabel(String(localized: "Annual income"))
                            .accessibilityHint(String(localized: "Amount in \(vm.country.currencyCode)"))
                            .onChange(of: vm.incomeString) { _, _ in vm.recalculateLive() }
                    }

                    Text(String(localized: "Financial Year: \(vm.financialYear)"))
                        .font(VTypography.caption1)
                        .foregroundStyle(VColors.textSecondary)
                }

                // Regime / Filing Status
                if vm.country == .india {
                    Section(header: VFormSectionHeader(String(localized: "Tax Regime"))) {
                        indiaRegimePicker(vm)

                        Picker(String(localized: "Income Type"), selection: Bindable(vm).incomeSourceType) {
                            ForEach(IncomeSourceType.allCases, id: \.self) { t in
                                Text(t.displayName).tag(t)
                            }
                        }
                        .pickerStyle(.menu)
                        .fixedSize(horizontal: false, vertical: true)
                        .onChange(of: vm.incomeSourceType) { _, _ in vm.recalculateLive() }
                    }

                    if vm.indiaRegime == .oldRegime {
                        Section {
                            if let dob = vm.dateOfBirth {
                                DatePicker(
                                    String(localized: "Date of Birth"),
                                    selection: Binding(
                                        get: { dob },
                                        set: { vm.dateOfBirth = $0; vm.recalculateLive() }
                                    ),
                                    in: ...Date.now,
                                    displayedComponents: .date
                                )
                                Button(String(localized: "Clear Date of Birth"), role: .destructive) {
                                    vm.dateOfBirth = nil
                                    vm.recalculateLive()
                                }
                            } else {
                                Button(String(localized: "Set Date of Birth")) {
                                    vm.dateOfBirth = Calendar.current.date(byAdding: .year, value: -30, to: .now) ?? .now
                                    vm.recalculateLive()
                                }
                            }

                            Toggle(String(localized: "Parents are senior citizens (80D)"), isOn: Binding(
                                get: { vm.advancedInputs.indiaParentsSeniorCitizen },
                                set: {
                                    vm.advancedInputs.indiaParentsSeniorCitizen = $0
                                    vm.recalculateLive()
                                }
                            ))
                        } header: {
                            VFormSectionHeader(String(localized: "Age (for senior citizen slabs)"))
                        } footer: {
                            Text(String(localized: "Senior citizens (60+) and super-senior citizens (80+) have higher basic exemption limits under the old regime."))
                        }

                        Section {
                            HStack {
                                Text(vm.country.currencySymbol)
                                    .foregroundStyle(VColors.textSecondary)
                                TextField(String(localized: "Annual basic salary + DA"), text: Bindable(vm).indiaBasicSalaryString, prompt: Text(String(localized: "Annual basic salary + DA")).foregroundStyle(VColors.placeholderText))
                                    .vFormField()
                                    #if os(iOS) || os(visionOS)
                                    .keyboardType(.numberPad)
                                    #endif
                                    .onChange(of: vm.indiaBasicSalaryString) { _, _ in vm.recalculateLive() }
                            }
                            HStack {
                                Text(vm.country.currencySymbol)
                                    .foregroundStyle(VColors.textSecondary)
                                TextField(String(localized: "Annual HRA received"), text: Bindable(vm).indiaHRAPaidString, prompt: Text(String(localized: "Annual HRA received")).foregroundStyle(VColors.placeholderText))
                                    .vFormField()
                                    #if os(iOS) || os(visionOS)
                                    .keyboardType(.numberPad)
                                    #endif
                                    .onChange(of: vm.indiaHRAPaidString) { _, _ in vm.recalculateLive() }
                            }
                            HStack {
                                Text(vm.country.currencySymbol)
                                    .foregroundStyle(VColors.textSecondary)
                                TextField(String(localized: "Annual rent paid"), text: Bindable(vm).indiaRentPaidString, prompt: Text(String(localized: "Annual rent paid")).foregroundStyle(VColors.placeholderText))
                                    .vFormField()
                                    #if os(iOS) || os(visionOS)
                                    .keyboardType(.numberPad)
                                    #endif
                                    .onChange(of: vm.indiaRentPaidString) { _, _ in vm.recalculateLive() }
                            }
                            Toggle(String(localized: "Metro city"), isOn: Binding(
                                get: { vm.advancedInputs.indiaMetroCity },
                                set: {
                                    vm.advancedInputs.indiaMetroCity = $0
                                    vm.recalculateLive()
                                }
                            ))
                        } header: {
                            VFormSectionHeader(String(localized: "HRA Exemption"))
                        } footer: {
                            Text(String(localized: "HRA exemption uses the minimum of actual HRA, rent minus 10% of salary, and 50%/40% of salary."))
                        }
                    }
                } else if vm.country == .unitedKingdom {
                    ukSections(vm)
                } else if vm.country == .australia {
                    auSections(vm)
                } else if vm.country == .canada {
                    caSections(vm)
                } else {
                    Section {
                        Picker(String(localized: "Status"), selection: Bindable(vm).filingStatus) {
                            ForEach(USFilingStatus.allCases, id: \.self) { s in
                                Text(s.displayName).tag(s)
                            }
                        }
                        .onChange(of: vm.filingStatus) { _, _ in vm.recalculateLive() }
                    } header: {
                        VFormSectionHeader(String(localized: "Filing Status"))
                    } footer: {
                        if vm.filingStatus == .qualifyingSurvivingSpouse {
                            Text(
                                String(localized: "Use this status only during the two tax years after a spouse's death if you still meet IRS eligibility requirements.")
                            )
                        }
                    }

                    Section {
                        contributionAmountField(
                            vm: vm,
                            title: String(localized: "401(k) contributed YTD"),
                            text: Bindable(vm).us401kContributedString,
                            currencyCode: vm.country.currencyCode
                        )
                        // Asked, not assumed: Roth deferrals are made after tax, so treating
                        // them as pre-tax would understate a Roth saver's bill.
                        HStack {
                            Text(String(localized: "401(k) is Roth (after tax)"))
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { vm.advancedInputs.us401kIsRoth },
                                set: {
                                    vm.advancedInputs.us401kIsRoth = $0
                                    vm.recalculateLive()
                                }
                            ))
                            .labelsHidden()
                            .accessibilityIdentifier("tax-401k-is-roth-toggle")
                        }
                        .accessibilityElement(children: .combine)

                        contributionAmountField(
                            vm: vm,
                            title: String(localized: "IRA contributed YTD"),
                            text: Bindable(vm).usIRAContributedString,
                            currencyCode: vm.country.currencyCode
                        )
                        contributionAmountField(
                            vm: vm,
                            title: String(localized: "HSA contributed YTD"),
                            text: Bindable(vm).usHSAContributedString,
                            currencyCode: vm.country.currencyCode
                        )
                        HStack {
                            Text(String(localized: "HSA family coverage"))
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { vm.advancedInputs.usHSAFamilyCoverage },
                                set: {
                                    vm.advancedInputs.usHSAFamilyCoverage = $0
                                    vm.recalculateLive()
                                }
                            ))
                            .labelsHidden()
                        }
                        .accessibilityElement(children: .combine)
                    } header: {
                        VFormSectionHeader(String(localized: "Retirement & HSA Contributions"))
                    } footer: {
                        Text(String(localized: "Traditional 401(k) and HSA contributions reduce your federal income tax estimate, but not Social Security or Medicare. IRA contributions are tracked for headroom only — their deductibility depends on workplace plan coverage, which Vittora does not know."))
                            .foregroundStyle(VColors.textSecondary)
                    }

                    if !vm.usContributionUtilization.isEmpty {
                        Section(header: VFormSectionHeader(String(localized: "Contribution Headroom"))) {
                            ForEach(vm.usContributionUtilization) { item in
                                VStack(alignment: .leading, spacing: VSpacing.sm) {
                                    HStack {
                                        Text(item.title)
                                        Spacer()
                                        Text(
                                            "\(item.contributed.formatted(.currency(code: vm.country.currencyCode))) / \(item.statutoryLimit.formatted(.currency(code: vm.country.currencyCode)))"
                                        )
                                        .font(VTypography.caption1.bold())
                                    }
                                    // Decorative: the amounts above and the
                                    // "N remaining" line below already carry this
                                    // value. As its own element it is a 4pt-tall
                                    // interaction target.
                                    ProgressView(value: item.utilizationFraction)
                                        .tint(item.headroom > 0 ? VColors.primary : VColors.warning)
                                        .accessibilityHidden(true)
                                    Text(
                                        String(
                                            localized: "\(item.headroom.formatted(.currency(code: vm.country.currencyCode))) remaining"
                                        )
                                    )
                                    .font(VTypography.caption2)
                                    .foregroundStyle(VColors.textSecondary)
                                }
                            }
                        }
                    }
                }

                // Deductions (old regime India or itemized US)
                let showDeductions = vm.country == .unitedStates
                    || vm.country == .unitedKingdom
                    || vm.country == .australia
                    || vm.country == .canada
                    || vm.indiaRegime == .oldRegime
                if showDeductions {
                    Section {
                        ForEach($bindableVM.customDeductions) { $deduction in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(deduction.name)
                                        .font(VTypography.body)
                                    if let section = deduction.section {
                                        Text(section)
                                            .font(VTypography.caption1)
                                            .foregroundStyle(VColors.primaryOnSurface)
                                    }
                                }
                                Spacer()
                                Text(deduction.amount.formatted(.currency(code: vm.country.currencyCode)))
                                    .font(VTypography.bodyBold)
                                    .foregroundStyle(VColors.income)
                            }
                        }
                        .onDelete { offsets in vm.removeDeduction(at: offsets) }
                    } header: {
                        VFormSectionHeader(String(localized: "Deductions"))
                    } footer: {
                        AddDeductionFooter(country: vm.country, onAdd: { name, amount, section in
                            vm.addDeduction(name: name, amount: amount, section: section)
                        })
                    }

                    if let utilization = vm.section80CUtilization {
                        Section(header: VFormSectionHeader(String(localized: "Section 80C Utilization"))) {
                            VStack(alignment: .leading, spacing: VSpacing.sm) {
                                HStack {
                                    Text(String(localized: "Used"))
                                    Spacer()
                                    Text(
                                        "\(utilization.allowed.formatted(.currency(code: vm.country.currencyCode))) / \(utilization.statutoryCap.formatted(.currency(code: vm.country.currencyCode)))"
                                    )
                                    .font(VTypography.bodyBold)
                                }
                                // Same as above: the allowed / cap amounts are
                                // stated in the row directly above this bar.
                                ProgressView(value: Double(truncating: (utilization.allowed / utilization.statutoryCap) as NSDecimalNumber))
                                    .tint(VColors.primary)
                                    .accessibilityHidden(true)
                                if utilization.claimed > utilization.allowed {
                                    Text(String(localized: "Claims above ₹1.5 lakh are capped for tax calculation."))
                                        .font(VTypography.caption1)
                                        .foregroundStyle(VColors.warning)
                                }
                            }
                        }
                    }

                    if vm.indiaDeductionUtilization.count > 1 {
                        Section(header: VFormSectionHeader(String(localized: "Section Caps"))) {
                            ForEach(vm.indiaDeductionUtilization.filter { $0.sectionKey != "80C" }) { item in
                                HStack {
                                    Text(item.sectionKey)
                                    Spacer()
                                    Text(
                                        "\(item.allowed.formatted(.currency(code: vm.country.currencyCode))) / \(item.statutoryCap.formatted(.currency(code: vm.country.currencyCode)))"
                                    )
                                    .font(VTypography.caption1)
                                }
                            }
                        }
                    }
                }

                // Live estimate preview
                if let live = vm.liveEstimate {
                    Section(header: VFormSectionHeader(String(localized: "Live Estimate"))) {
                        if vm.country == .unitedStates {
                            USTaxFederalEstimateLabel()
                                .listRowInsets(EdgeInsets())
                                .listRowBackground(Color.clear)
                        }
                        let estimateLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: VSpacing.xs))
                            : AnyLayout(HStackLayout())
                        estimateLayout {
                            Text(String(localized: "Estimated Tax"))
                            if !dynamicTypeSize.isAccessibilitySize {
                                Spacer()
                            }
                            Text(live.finalTax.formatted(.currency(code: vm.country.currencyCode)))
                                .font(VTypography.bodyBold)
                                .foregroundStyle(VColors.textPrimary)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(String(localized: "Estimated tax"))
                        .accessibilityValue(live.finalTax.formatted(.currency(code: vm.country.currencyCode)))
                        let rateLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: VSpacing.xs))
                            : AnyLayout(HStackLayout())
                        rateLayout {
                            Text(String(localized: "Effective Rate"))
                            if !dynamicTypeSize.isAccessibilitySize {
                                Spacer()
                            }
                            Text((live.effectiveRate * 100).formatted(.number.precision(.fractionLength(1))) + "%")
                                .font(VTypography.bodyBold)
                                .foregroundStyle(VColors.textPrimary)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(String(localized: "Effective rate"))
                        .accessibilityValue(
                            (live.effectiveRate * 100).formatted(.number.precision(.fractionLength(1))) + "%"
                        )
                    }
                }

                if let comparison = vm.liveComparison {
                    Section(header: VFormSectionHeader(String(localized: "Live Comparison"))) {
                        TaxComparisonView(comparison: comparison)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                }

                if let error = vm.error {
                    Section {
                        VInlineErrorText(error)
                    }
                }

                Section {
                    TaxDisclaimerView()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            .vListContentTint()
        }
        .vListSelectionTint()
    }

    /// Canadian inputs. Province comes first and is the most consequential field on
    /// the screen: provincial tax is a second full bracket table, not a surcharge, so
    /// the wrong province is wrong by thousands rather than by a rounding amount.
    @ViewBuilder
    private func caSections(_ vm: TaxProfileFormViewModel) -> some View {
        Section {
            Picker(String(localized: "Province or territory"), selection: Bindable(vm).advancedInputs.caProvince) {
                ForEach(CAProvince.allCases, id: \.self) { province in
                    Text(province.displayName).tag(province)
                }
            }
            .onChange(of: vm.advancedInputs.caProvince) { _, _ in vm.recalculateLive() }
            .accessibilityIdentifier("ca-province-picker")

            Picker(String(localized: "Income Type"), selection: Bindable(vm).incomeSourceType) {
                ForEach(IncomeSourceType.allCases, id: \.self) { type in
                    Text(type.displayName).tag(type)
                }
            }
            .onChange(of: vm.incomeSourceType) { _, _ in vm.recalculateLive() }
        } header: {
            VFormSectionHeader(String(localized: "Where You Live"))
        } footer: {
            Text(String(localized: "Your province of residence on 31 December decides your provincial tax. Quebec is handled separately, including its federal abatement and QPP."))
        }

        Section {
            contributionAmountField(
                vm: vm,
                title: String(localized: "RRSP contributions"),
                text: Bindable(vm).caRRSPContributionsString,
                currencyCode: vm.country.currencyCode
            )
            contributionAmountField(
                vm: vm,
                title: String(localized: "Capital gains"),
                text: Bindable(vm).caCapitalGainsString,
                currencyCode: vm.country.currencyCode
            )
        } header: {
            VFormSectionHeader(String(localized: "RRSP & Gains"))
        } footer: {
            Text(String(localized: "RRSP contributions are deducted from income — this defers tax rather than removing it. Half of a capital gain is included in income."))
        }
    }

    /// Australian inputs. Private hospital cover comes first because it is the one
    /// that silently costs money when left alone: the surcharge is charged by
    /// default, so a user who holds cover must say so to stop paying for it here.
    @ViewBuilder
    private func auSections(_ vm: TaxProfileFormViewModel) -> some View {
        Section {
            Toggle(isOn: Bindable(vm).advancedInputs.auHasPrivateHospitalCover) {
                Text(String(localized: "I have private hospital cover"))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .onChange(of: vm.advancedInputs.auHasPrivateHospitalCover) { _, _ in vm.recalculateLive() }
            .accessibilityIdentifier("au-private-cover-toggle")
        } header: {
            VFormSectionHeader(String(localized: "Medicare"))
        } footer: {
            Text(String(localized: "Without private hospital cover, the Medicare levy surcharge applies above the income threshold. The 2% Medicare levy applies either way."))
        }

        Section {
            contributionAmountField(
                vm: vm,
                title: String(localized: "Concessional super this year"),
                text: Bindable(vm).auConcessionalSuperString,
                currencyCode: vm.country.currencyCode
            )
            contributionAmountField(
                vm: vm,
                title: String(localized: "Capital gains"),
                text: Bindable(vm).auCapitalGainsString,
                currencyCode: vm.country.currencyCode
            )
            Toggle(isOn: Bindable(vm).advancedInputs.auCapitalGainsEligibleForDiscount) {
                Text(String(localized: "Asset held more than 12 months"))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .onChange(of: vm.advancedInputs.auCapitalGainsEligibleForDiscount) { _, _ in vm.recalculateLive() }
            .accessibilityIdentifier("au-cgt-discount-toggle")
        } header: {
            VFormSectionHeader(String(localized: "Super & Gains"))
        } footer: {
            Text(String(localized: "Enter salary sacrifice and personal deductible contributions, not your employer's Super Guarantee, with annual income before salary sacrifice. They reduce assessable income up to the yearly cap. A gain on an asset held more than 12 months is halved before it is taxed."))
        }
    }

    /// UK inputs. Region first, because it changes the bands rather than adding to
    /// them, and a user who misses it gets the wrong answer rather than a partial one.
    @ViewBuilder
    private func ukSections(_ vm: TaxProfileFormViewModel) -> some View {
        Section {
            Toggle(isOn: Bindable(vm).advancedInputs.ukIsScottishTaxpayer) {
                Text(String(localized: "Scottish taxpayer"))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .onChange(of: vm.advancedInputs.ukIsScottishTaxpayer) { _, _ in vm.recalculateLive() }
            .accessibilityIdentifier("uk-scottish-taxpayer-toggle")

            Picker(String(localized: "Income Type"), selection: Bindable(vm).incomeSourceType) {
                ForEach(IncomeSourceType.allCases, id: \.self) { type in
                    Text(type.displayName).tag(type)
                }
            }
            .onChange(of: vm.incomeSourceType) { _, _ in vm.recalculateLive() }
        } header: {
            VFormSectionHeader(String(localized: "Where You Pay"))
        } footer: {
            Text(String(localized: "Scottish rates apply to earnings only. Savings and dividends are taxed at UK-wide rates wherever you live. Employment pays National Insurance Class 1; self-employment pays Class 4."))
        }

        Section {
            contributionAmountField(
                vm: vm,
                title: String(localized: "Dividend income"),
                text: Bindable(vm).ukDividendIncomeString,
                currencyCode: vm.country.currencyCode
            )
            contributionAmountField(
                vm: vm,
                title: String(localized: "Savings interest"),
                text: Bindable(vm).ukSavingsIncomeString,
                currencyCode: vm.country.currencyCode
            )
            contributionAmountField(
                vm: vm,
                title: String(localized: "Capital gains"),
                text: Bindable(vm).ukCapitalGainsString,
                currencyCode: vm.country.currencyCode
            )
        } header: {
            VFormSectionHeader(String(localized: "Other Income"))
        } footer: {
            Text(String(localized: "Each has its own allowance and rates. Enter gains after any reliefs and before the annual exempt amount."))
        }
    }

    @ViewBuilder
    private func indiaRegimePicker(_ vm: TaxProfileFormViewModel) -> some View {
        #if os(iOS) || os(visionOS)
        if horizontalSizeClass == .compact {
            regimePicker(vm).pickerStyle(.menu)
        } else {
            regimePicker(vm).pickerStyle(.segmented)
        }
        #else
        regimePicker(vm).pickerStyle(.segmented)
        #endif
    }

    private func regimePicker(_ vm: TaxProfileFormViewModel) -> some View {
        Picker(String(localized: "Regime"), selection: Bindable(vm).indiaRegime) {
            ForEach(IndiaRegime.allCases, id: \.self) { regime in
                Text(regime.displayName).tag(regime)
            }
        }
        .onChange(of: vm.indiaRegime) { _, _ in vm.recalculateLive() }
    }

    @ViewBuilder
    private func contributionAmountField(
        vm: TaxProfileFormViewModel,
        title: String,
        text: Binding<String>,
        currencyCode: String
    ) -> some View {
        contributionAmountRow(
            vm: vm,
            title: title,
            text: text,
            currencyCode: currencyCode,
            stacksVertically: dynamicTypeSize.isAccessibilitySize
        )
    }

    @ViewBuilder
    private func contributionAmountRow(
        vm: TaxProfileFormViewModel,
        title: String,
        text: Binding<String>,
        currencyCode: String,
        stacksVertically: Bool
    ) -> some View {
        let amountField = HStack {
            TextField("", text: text, prompt: Text("0").foregroundStyle(VColors.placeholderText))
                .vFormField(inline: true)
                #if os(iOS) || os(visionOS)
                .keyboardType(.decimalPad)
                .textContentType(nil)
                #endif
                .multilineTextAlignment(.trailing)
                .accessibilityLabel(title)
                .accessibilityHint(String(localized: "Amount in \(currencyCode)"))
                .onChange(of: text.wrappedValue) { _, _ in
                    vm.recalculateLive()
                }
        }

        if stacksVertically {
            VStack(alignment: .leading, spacing: VSpacing.xs) {
                Text(title)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                amountField
            }
        } else {
            HStack {
                Text(title)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                amountField
                    .frame(width: 120)
            }
        }
    }
}

// MARK: - Add Deduction Footer

private struct AddDeductionFooter: View {
    let country: TaxCountry
    let onAdd: (String, Decimal, String?) -> Void

    @State private var showSheet = false

    var body: some View {
        Button {
            showSheet = true
        } label: {
            Label(String(localized: "Add Deduction"), systemImage: "plus.circle")
        }
        .sheet(isPresented: $showSheet) {
            AddDeductionSheet(country: country, onAdd: { name, amount, section in
                onAdd(name, amount, section)
                showSheet = false
            })
        }
    }
}

private struct AddDeductionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let country: TaxCountry
    let onAdd: (String, Decimal, String?) -> Void

    @State private var name = ""
    @State private var amountString = ""
    @State private var section = ""

    private var parsedAmount: Decimal? { Decimal(localizedAmount: amountString) }
    private var canAdd: Bool {
        guard let parsedAmount, parsedAmount > 0 else { return false }
        return !name.isEmpty
    }

    private var indiaSections: [String] {
        ["80C", "80CCD(1B)", "80CCD(2)", "80D", "80D (Parents)", "HRA"]
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section(header: VFormSectionHeader(String(localized: "Name"), isRequired: true)) {
                        TextField(String(localized: "e.g. Life Insurance Premium"), text: $name, prompt: Text(String(localized: "e.g. Life Insurance Premium")).foregroundStyle(VColors.placeholderText))
                            .vFormField()
                    }
                    if country == .india {
                        Section(header: VFormSectionHeader(String(localized: "Section"))) {
                            Picker(String(localized: "Section"), selection: $section) {
                                Text(String(localized: "None")).tag("")
                                ForEach(indiaSections, id: \.self) { s in Text(s).tag(s) }
                            }
                        }
                    }
                    Section(header: VFormSectionHeader(String(localized: "Amount"), isRequired: true)) {
                        HStack {
                            Text(country.currencySymbol).foregroundStyle(VColors.textSecondary)
                            TextField("", text: $amountString, prompt: Text("0").foregroundStyle(VColors.placeholderText))
                                .vFormField()
                                #if os(iOS) || os(visionOS)
                                .keyboardType(.numberPad)
                                .textContentType(nil)
                                #endif
                                // VoiceOver announced this field as "0" — the
                                // placeholder was doubling as the label.
                                .accessibilityLabel(String(localized: "Amount"))
                        }
                    }
                }
                .vListContentTint()
            }
            .vListSelectionTint()
            .navigationTitle(String(localized: "Add Deduction"))
            #if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                    .vDialogCancelButton()
                }
                .vDialogToolbarItem()
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Add")) {
                        if let parsedAmount {
                            onAdd(name, parsedAmount, section.isEmpty ? nil : section)
                        }
                    }
                    .disabled(!canAdd)
                    .vDialogConfirmButton()
                }
                .vDialogToolbarItem()
            }
        }
    }
}
