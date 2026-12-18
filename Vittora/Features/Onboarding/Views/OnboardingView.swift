import SwiftUI
import VittoraCore
#if os(iOS) || os(visionOS)
import UIKit
#endif

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(iOS) || os(visionOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @State private var vm: OnboardingViewModel

    /// Widest the onboarding content column (fields, grids, summary, CTA) may
    /// grow on wide layouts; narrower screens are unaffected.
    private static let contentMaxWidth: CGFloat = 480

    init(createAccountUseCase: CreateAccountUseCase? = nil) {
        _vm = State(initialValue: OnboardingViewModel(createAccountUseCase: createAccountUseCase))
    }

    var body: some View {
        ZStack {
            VColors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Progress dots
                if vm.currentStep != .done {
                    progressDots
                        .padding(.top, VSpacing.xl)
                }

                // Step content. Deliberately NOT a paging TabView: the pager
                // keeps neighboring pages (each with text fields → its own
                // keyboard host) alive at once, which broke keyboard layout on
                // iPad and let it write a wrong page back mid-animation,
                // skipping the account step. Swiping would also bypass the
                // canAdvance validation gating. One step view at a time.
                Group {
                    switch vm.currentStep {
                    case .welcome:       WelcomeStepView()
                    case .currency:      CurrencyStepView(vm: vm)
                    case .profile:       ProfileStepView(vm: vm)
                    case .account:       AccountSetupStepView(vm: vm)
                    case .notifications: NotificationsStepView(vm: vm)
                    case .done:          DoneStepView(vm: vm)
                    }
                }
                // Same width cap as the CTA so fields, the account-type grid,
                // and the summary rows don't stretch edge-to-edge on wide
                // layouts (Mac windows, iPad). The outer frame keeps the capped
                // column centered and the transition area full-size.
                .frame(maxWidth: Self.contentMaxWidth)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
                .id(vm.currentStep)
                .animation(reduceMotion ? .none : .easeInOut, value: vm.currentStep)

                // CTA button, same cap.
                ctaButton
                    .frame(maxWidth: Self.contentMaxWidth)
                    .padding(.horizontal, VSpacing.screenPadding)
                    .padding(.bottom, VSpacing.xxxl)
            }
        }
        .alert(String(localized: "Error"), isPresented: Binding(
            get: { vm.error != nil },
            set: { if !$0 { vm.error = nil } }
        )) {
            Button(String(localized: "OK")) { vm.error = nil }
        } message: {
            Text(vm.error ?? "")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("onboarding-root")
        .onChange(of: vm.currentStep) { _, _ in
            // The step views own their FocusStates; when the CTA advances the
            // step, nothing clears them and the keyboard stays up over the next
            // step. Resign globally on every step change.
            dismissKeyboard()
        }
        #if os(iOS) || os(visionOS)
        .onChange(of: horizontalSizeClass, initial: true) { _, new in
            vm.isAccountSubStepEnabled = new == .compact
            if new != .compact { vm.accountSubStep = .type }
        }
        #endif
    }

    private func dismissKeyboard() {
        #if os(iOS) || os(visionOS)
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
        )
        #endif
    }

    // MARK: - Progress Dots

    private var progressDots: some View {
        HStack(spacing: 8) {
            ForEach(OnboardingViewModel.Step.allCases.filter { $0 != .done }, id: \.rawValue) { step in
                Capsule()
                    .fill(vm.currentStep.rawValue >= step.rawValue ? VColors.primary : VColors.primary.opacity(0.2))
                    .frame(width: vm.currentStep == step ? 24 : 8, height: 8)
                    .animation(reduceMotion ? .none : .spring(duration: 0.3), value: vm.currentStep)
            }
        }
        .padding(.bottom, VSpacing.lg)
    }

    // MARK: - CTA Button

    private var isEnabled: Bool { vm.canAdvance && !vm.isSaving }

    private var ctaButton: some View {
        Button {
            guard vm.canAdvance, !vm.isSaving else { return }
            if vm.currentStep == .done {
                Task {
                    await vm.complete(appState: appState)
                }
            } else {
                vm.advance()
            }
        } label: {
            HStack {
                if vm.isSaving {
                    ProgressView()
                        .tint(.black)
                }
                Text(buttonTitle)
                    .font(VTypography.bodyBold)
                if vm.currentStep != .done && !vm.isSaving {
                    Image(systemName: "arrow.right")
                        .font(.body.bold())
                }
            }
            .frame(maxWidth: .infinity)
            .padding(VSpacing.md)
            // Reads as unavailable when it is. It stayed solid brand green
            // while inert, so pressing it with an empty name did nothing at
            // all — no advance, no error, no hint that anything was missing.
            .background(isEnabled ? VColors.primary : VColors.controlDisabled)
            .foregroundStyle(VColors.onPrimary)
            .clipShape(RoundedRectangle(cornerRadius: VSpacing.cornerRadiusMD))
        }
        // .plain: the label is fully custom; without this, macOS wraps it in
        // the standard AppKit button bezel (a gray rounded container).
        .buttonStyle(.plain)
        // Actually disabled, not just guarded inside the action. This screen
        // kept the af8b34c8 pattern the twelve forms were moved off: the guard
        // made the tap inert while the control still looked live. An explicit
        // colour is used above because SwiftUI's own ~30% dimming fails the
        // contrast audit.
        .disabled(!isEnabled)
        .accessibilityRespondsToUserInteraction(isEnabled)
        .accessibilityValue(
            isEnabled
                ? String(localized: "Available")
                : String(localized: "Unavailable")
        )
        .accessibilityIdentifier("onboarding-next-button")
    }

    private var buttonTitle: String {
        switch vm.currentStep {
        case .welcome:  return String(localized: "Get Started")
        case .currency: return String(localized: "Continue")
        case .profile:  return String(localized: "Set Up Account")
        case .account:  return (vm.isAccountSubStepEnabled && vm.accountSubStep == .type)
                            ? String(localized: "Continue")
                            : String(localized: "Review Setup")
        case .notifications:
            return String(localized: "Continue")
        case .done:     return String(localized: "Start Tracking")
        }
    }

}

// MARK: - Step Views

private struct WelcomeStepView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Accessibility sizes: Spacers make ViewThatFits believe the non-scrolling
        // layout fits, then title1 + feature rows clip under the pinned CTA.
        if dynamicTypeSize.isAccessibilitySize {
            ScrollView {
                content(includeSpacers: false)
            }
        } else {
            ViewThatFits(in: .vertical) {
                content(includeSpacers: true)
                ScrollView { content(includeSpacers: false) }
            }
        }
    }

    private func content(includeSpacers: Bool) -> some View {
        VStack(spacing: VSpacing.lg) {
            if includeSpacers { Spacer() }

            Image("OnboardingAppLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(
                    width: dynamicTypeSize.isAccessibilitySize ? 64 : 88,
                    height: dynamicTypeSize.isAccessibilitySize ? 64 : 88
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .accessibilityHidden(true)

            VStack(spacing: VSpacing.sm) {
                Text(String(localized: "Welcome to Vittora"))
                    .font(dynamicTypeSize.isAccessibilitySize ? VTypography.title2.bold() : VTypography.title1.bold())
                    .foregroundStyle(VColors.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("onboarding-welcome-title")

                Text(String(localized: "Your all-in-one personal finance companion for tracking money, budgets, goals, taxes and more."))
                    .font(VTypography.body)
                    .foregroundStyle(VColors.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, VSpacing.xl)
            }

            VStack(alignment: .leading, spacing: VSpacing.md) {
                FeatureRow(icon: "chart.pie.fill",   text: String(localized: "Track income & expenses"), tint: .blue)
                FeatureRow(icon: "target",            text: String(localized: "Set and manage budgets"), tint: .green)
                FeatureRow(icon: "star.circle.fill",  text: String(localized: "Save towards your goals"), tint: .orange)
                FeatureRow(icon: "person.2.fill",     text: String(localized: "Split expenses with friends"), tint: .purple)
                FeatureRow(icon: "building.columns",  text: String(localized: "Estimate your taxes"), tint: .teal)
            }
            .padding(.horizontal, VSpacing.xl)

            if includeSpacers { Spacer() }
        }
        .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? VSpacing.md : 0)
    }
}

private struct FeatureRow: View {
    let icon: String
    let text: String
    var tint: VColors.IconTint = .green

    var body: some View {
        HStack(alignment: .top, spacing: VSpacing.md) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(VColors.iconTint(tint))
                .frame(width: 28)
                .accessibilityHidden(true)
            Text(text)
                .font(VTypography.body)
                .foregroundStyle(VColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct CurrencyStepView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Bindable var vm: OnboardingViewModel

    var body: some View {
        VStack(spacing: VSpacing.lg) {
            Spacer()

            ZStack {
                Circle()
                    .fill(VColors.primary)
                    .frame(width: 76, height: 76)
                Text(selectedCurrencySymbol)
                    .font(.system(.largeTitle, design: .rounded).weight(.medium))
                    .foregroundStyle(VColors.onPrimary)
            }
            .accessibilityHidden(true)
            .accessibilityIdentifier("brand-mark-currency")

            VStack(spacing: VSpacing.sm) {
                Text(String(localized: "Choose Your Currency"))
                    .font(VTypography.title2.bold())
                    .foregroundStyle(VColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(String(localized: "This will be your default display currency."))
                    .font(VTypography.body)
                    .foregroundStyle(VColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(vm.supportedCurrencies, id: \.code) { currency in
                        Button {
                            vm.selectedCurrencyCode = currency.code
                        } label: {
                            HStack(spacing: VSpacing.md) {
                                if !dynamicTypeSize.isAccessibilitySize,
                                   let flag = currencyFlagImage(for: currency.code) {
                                    flag
                                        .accessibilityHidden(true)
                                }
                                Text("\(currency.name) (\(currency.code))")
                                    .font(VTypography.body)
                                    .foregroundStyle(VColors.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: VSpacing.sm)
                                if vm.selectedCurrencyCode == currency.code {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(VColors.primary)
                                        .accessibilityHidden(true)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(VSpacing.md)
                            .background(vm.selectedCurrencyCode == currency.code
                                        ? VColors.primary.opacity(0.08) : Color.clear)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(currency.name), \(currency.code)")
                        .accessibilityAddTraits(vm.selectedCurrencyCode == currency.code ? .isSelected : [])
                        .accessibilityIdentifier("onboarding-currency-\(currency.code)")
                        Divider()
                    }
                }
                .background(VColors.secondaryBackground)
                .cornerRadius(VSpacing.cornerRadiusCard)
                .padding(.horizontal, VSpacing.screenPadding)
            }

            Spacer()
        }
    }

    private var selectedCurrencySymbol: String {
        CurrencyDefaults.symbol(for: vm.selectedCurrencyCode)
    }
}

private struct ProfileStepView: View {
    @Bindable var vm: OnboardingViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: VSpacing.lg) {
            Spacer()

            Image(systemName: "person.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(VColors.primary)
                .accessibilityHidden(true)

            VStack(spacing: VSpacing.sm) {
                Text(String(localized: "What should we call you?"))
                    .font(VTypography.title2.bold())
                    .foregroundStyle(VColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(String(localized: "Enter your name. You can change this in settings anytime."))
                    .font(VTypography.body)
                    .foregroundStyle(VColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, VSpacing.xl)
            }

            // canAdvance gates the profile step on hasValidProfileName, so
            // this is a required field and now says so.
            VRequiredFieldLabel(String(localized: "Your name"))
                .font(VTypography.caption1.bold())
                .foregroundStyle(VColors.textSecondary)

            TextField(String(localized: "Your name"), text: $vm.userName, prompt: Text(String(localized: "Your name")).foregroundStyle(VColors.placeholderText))
                .vFormField()
                .font(VTypography.title3)
                .multilineTextAlignment(.center)
                #if os(iOS) || os(visionOS)
                .textContentType(.name)
                #endif
                .padding(VSpacing.md)
                .background(VColors.secondaryBackground)
                .cornerRadius(VSpacing.cornerRadiusMD)
                .padding(.horizontal, VSpacing.xl)
                .accessibilityIdentifier("onboarding-name-field")
                .focused($isFocused)
                .onSubmit { isFocused = false }

            Spacer()
        }
        #if os(iOS)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(String(localized: "Done")) { isFocused = false }
            }
        }
        #endif
    }
}

private struct AccountSetupStepView: View {
    @Bindable var vm: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var focusedField: AccountField?

    private enum AccountField { case name, balance }

    private var columns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        return [
            GridItem(.flexible(), spacing: VSpacing.md),
            GridItem(.flexible(), spacing: VSpacing.md),
        ]
    }

    var body: some View {
        if vm.isAccountSubStepEnabled {
            ZStack {
                if vm.accountSubStep == .type {
                    typeSelectionStep
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading),
                            removal: .move(edge: .leading)
                        ))
                } else {
                    accountDetailsStep
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .move(edge: .trailing)
                        ))
                }
            }
            .animation(reduceMotion ? .none : .easeInOut(duration: 0.35), value: vm.accountSubStep)
        } else {
            combinedStep
        }
    }

    private var combinedStep: some View {
        ScrollView {
            VStack(spacing: VSpacing.lg) {
                Spacer(minLength: VSpacing.xl)

                Image(systemName: "wallet.pass.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(VColors.primary)
                    .accessibilityHidden(true)

                VStack(spacing: VSpacing.sm) {
                    Text(String(localized: "Set Up Your First Account"))
                        .font(VTypography.title2.bold())
                        .foregroundStyle(VColors.textPrimary)
                    Text(String(localized: "Create the account where you usually keep or move money. You can always add more later."))
                        .font(VTypography.body)
                        .foregroundStyle(VColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, VSpacing.xl)
                }

                VStack(spacing: VSpacing.md) {
                    VStack(alignment: .leading, spacing: VSpacing.sm) {
                        VRequiredFieldLabel(String(localized: "Account Name"))
                            .font(VTypography.caption1.bold())
                            .foregroundStyle(VColors.textSecondary)

                        TextField(String(localized: "Main Account"), text: $vm.accountName, prompt: Text(String(localized: "Main Account")).foregroundStyle(VColors.placeholderText))
                            .vFormField()
                            .padding(VSpacing.md)
                            .background(VColors.secondaryBackground)
                            .cornerRadius(VSpacing.cornerRadiusMD)
                            .accessibilityIdentifier("onboarding-account-name-field")
                            .focused($focusedField, equals: .name)
                            .onSubmit { focusedField = .balance }
                    }

                    VStack(alignment: .leading, spacing: VSpacing.sm) {
                        Text(String(localized: "Opening Balance"))
                            .font(VTypography.caption1.bold())
                            .foregroundStyle(VColors.textSecondary)

                        HStack(spacing: VSpacing.sm) {
                            Text(vm.selectedCurrencyCode)
                                .font(VTypography.bodyBold)
                                .foregroundStyle(VColors.primary)
                                .padding(.horizontal, VSpacing.sm)
                                .padding(.vertical, VSpacing.xs)
                                .background(VColors.primary.opacity(0.12))
                                .cornerRadius(VSpacing.cornerRadiusSM)

                            TextField(String(localized: "0"), text: $vm.openingBalance, prompt: Text(String(localized: "0")).foregroundStyle(VColors.placeholderText))
                                .vFormField()
                                #if os(iOS) || os(visionOS)
                                .keyboardType(.decimalPad)
                                .textContentType(nil)
                                #endif
                                .accessibilityIdentifier("onboarding-opening-balance-field")
                                .focused($focusedField, equals: .balance)
                        }
                        .padding(VSpacing.md)
                        .background(VColors.secondaryBackground)
                        .cornerRadius(VSpacing.cornerRadiusMD)

                        Text(String(localized: "Use a positive amount for what you currently have in this account."))
                            .font(VTypography.caption2)
                            .foregroundStyle(VColors.textSecondary)
                    }

                    VStack(alignment: .leading, spacing: VSpacing.sm) {
                        Text(String(localized: "Account Type"))
                            .font(VTypography.caption1.bold())
                            .foregroundStyle(VColors.textSecondary)

                        LazyVGrid(columns: columns, spacing: VSpacing.md) {
                            ForEach(AccountType.allCases, id: \.self) { type in
                                accountTypeCard(for: type)
                            }
                        }
                    }
                }
                .padding(.horizontal, VSpacing.screenPadding)

                Spacer(minLength: VSpacing.xl)
            }
        }
        #if os(iOS)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(String(localized: "Done")) { focusedField = nil }
            }
        }
        #endif
    }

    private var typeSelectionStep: some View {
        ScrollView {
            VStack(spacing: VSpacing.lg) {
                Spacer(minLength: VSpacing.xl)

                Image(systemName: "wallet.pass.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(VColors.primary)
                    .accessibilityHidden(true)

                VStack(spacing: VSpacing.sm) {
                    Text(String(localized: "Set Up Your First Account"))
                        .font(VTypography.title2.bold())
                        .foregroundStyle(VColors.textPrimary)
                    Text(String(localized: "What type of account would you like to create?"))
                        .font(VTypography.body)
                        .foregroundStyle(VColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, VSpacing.xl)
                }

                LazyVGrid(columns: columns, spacing: VSpacing.md) {
                    ForEach(AccountType.allCases, id: \.self) { type in
                        accountTypeCard(for: type)
                    }
                }
                .padding(.horizontal, VSpacing.screenPadding)

                Spacer(minLength: VSpacing.xl)
            }
        }
    }

    private var accountDetailsStep: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(spacing: VSpacing.lg) {
                Spacer(minLength: VSpacing.xl)

                AccountTypeIcon(type: vm.selectedAccountType, size: 64)

                VStack(spacing: VSpacing.sm) {
                    Text(String(localized: "Account Details"))
                        .font(VTypography.title2.bold())
                        .foregroundStyle(VColors.textPrimary)
                    Text(String(localized: "Give your account a name and set your opening balance."))
                        .font(VTypography.body)
                        .foregroundStyle(VColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, VSpacing.xl)
                }

                VStack(spacing: VSpacing.md) {
                    VStack(alignment: .leading, spacing: VSpacing.sm) {
                        VRequiredFieldLabel(String(localized: "Account Name"))
                            .font(VTypography.caption1.bold())
                            .foregroundStyle(VColors.textSecondary)

                        TextField(String(localized: "Main Account"), text: $vm.accountName, prompt: Text(String(localized: "Main Account")).foregroundStyle(VColors.placeholderText))
                            .vFormField()
                            .padding(VSpacing.md)
                            .background(VColors.secondaryBackground)
                            .cornerRadius(VSpacing.cornerRadiusMD)
                            .accessibilityIdentifier("onboarding-account-name-field")
                            .focused($focusedField, equals: .name)
                            .onSubmit { focusedField = .balance }
                    }

                    VStack(alignment: .leading, spacing: VSpacing.sm) {
                        Text(String(localized: "Opening Balance"))
                            .font(VTypography.caption1.bold())
                            .foregroundStyle(VColors.textSecondary)

                        HStack(spacing: VSpacing.sm) {
                            Text(vm.selectedCurrencyCode)
                                .font(VTypography.bodyBold)
                                .foregroundStyle(VColors.primary)
                                .padding(.horizontal, VSpacing.sm)
                                .padding(.vertical, VSpacing.xs)
                                .background(VColors.primary.opacity(0.12))
                                .cornerRadius(VSpacing.cornerRadiusSM)

                            TextField(String(localized: "0"), text: $vm.openingBalance, prompt: Text(String(localized: "0")).foregroundStyle(VColors.placeholderText))
                                .vFormField()
                                #if os(iOS) || os(visionOS)
                                .keyboardType(.decimalPad)
                                .textContentType(nil)
                                #endif
                                .accessibilityIdentifier("onboarding-opening-balance-field")
                                .focused($focusedField, equals: .balance)
                        }
                        .padding(VSpacing.md)
                        .background(VColors.secondaryBackground)
                        .cornerRadius(VSpacing.cornerRadiusMD)

                        Text(String(localized: "Use a positive amount for what you currently have in this account."))
                            .font(VTypography.caption2)
                            .foregroundStyle(VColors.textSecondary)
                    }
                }
                .padding(.horizontal, VSpacing.screenPadding)
                .id("account-fields")

                Spacer(minLength: VSpacing.xl)
            }
        }
        // With the keyboard up, the header eats the small visible window and
        // the balance field sits clipped below the fold. Bring the fields
        // group to the top whenever either field gains focus.
        .onChange(of: focusedField) { _, newValue in
            guard newValue != nil else { return }
            if reduceMotion {
                proxy.scrollTo("account-fields", anchor: .top)
            } else {
                withAnimation {
                    proxy.scrollTo("account-fields", anchor: .top)
                }
            }
        }
        #if os(iOS)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(String(localized: "Done")) { focusedField = nil }
            }
        }
        #endif
        }
    }

    @ViewBuilder
    private func accountTypeCard(for type: AccountType) -> some View {
        Button {
            vm.selectedAccountType = type
        } label: {
            VStack(spacing: VSpacing.sm) {
                AccountTypeIcon(type: type, size: 40)
                    .accessibilityHidden(true)
                Text(type.displayName)
                    .font(VTypography.bodyBold)
                    .foregroundStyle(VColors.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            .padding(VSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: VSpacing.cornerRadiusCard)
                    .fill(vm.selectedAccountType == type ? VColors.primary.opacity(0.12) : VColors.secondaryBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: VSpacing.cornerRadiusCard)
                    .stroke(vm.selectedAccountType == type ? VColors.primary : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(type.displayName)
        .accessibilityAddTraits(vm.selectedAccountType == type ? .isSelected : [])
        .accessibilityIdentifier("onboarding-account-type-\(type.rawValue)")
    }
}

private struct NotificationsStepView: View {
    @Bindable var vm: OnboardingViewModel

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .accessibilityIdentifier("onboarding-notifications-step")
    }

    private var content: some View {
        VStack(spacing: VSpacing.lg) {
            Spacer()

            Image(systemName: "bell.badge.fill")
                .font(.system(size: 64))
                .foregroundStyle(VColors.primary)
                .accessibilityHidden(true)

            VStack(spacing: VSpacing.sm) {
                Text(String(localized: "Stay on top of your money"))
                    .font(VTypography.title2.bold())
                    .foregroundStyle(VColors.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("onboarding-notifications-title")

                Text(String(localized: "Get gentle reminders for budgets, bills, and goals — only when you want them."))
                    .font(VTypography.body)
                    .foregroundStyle(VColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, VSpacing.xl)
            }

            VStack(alignment: .leading, spacing: VSpacing.md) {
                FeatureRow(icon: "target", text: String(localized: "Budget limit alerts"), tint: .green)
                FeatureRow(icon: "calendar.badge.clock", text: String(localized: "Bill and debt due dates"), tint: .orange)
                FeatureRow(icon: "arrow.triangle.2.circlepath", text: String(localized: "Upcoming recurring transactions"), tint: .purple)
            }
            .padding(.horizontal, VSpacing.xl)

            Toggle(isOn: $vm.wantsNotifications) {
                VStack(alignment: .leading, spacing: VSpacing.xxs) {
                    Text(String(localized: "Enable reminders"))
                        .font(VTypography.bodyBold)
                        .foregroundStyle(VColors.textPrimary)
                    Text(String(localized: "You can change this anytime in Settings."))
                        .font(VTypography.caption2)
                        .foregroundStyle(VColors.textSecondary)
                }
            }
            .padding(VSpacing.cardPadding)
            .background(VColors.secondaryBackground)
            .cornerRadius(VSpacing.cornerRadiusCard)
            .padding(.horizontal, VSpacing.screenPadding)
            .accessibilityIdentifier("onboarding-notifications-toggle")

            Text(String(localized: "Vittora will ask for notification permission when you turn reminders on in Settings."))
                .font(VTypography.caption2)
                .foregroundStyle(VColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, VSpacing.xl)

            Spacer()
        }
    }
}

private struct DoneStepView: View {
    let vm: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: VSpacing.lg) {
            Spacer()

            Group {
                ZStack {
                    Circle()
                        .fill(VColors.primary)
                        .frame(width: 88, height: 88)
                    Image(systemName: "checkmark")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundStyle(VColors.onPrimary)
                }
            }
            .if(!reduceMotion) { view in
                view.symbolEffect(.bounce)
            }
            .accessibilityHidden(true)

            VStack(spacing: VSpacing.sm) {
                Text(String(localized: "You're all set!"))
                    .font(VTypography.title1.bold())
                    .foregroundStyle(VColors.textPrimary)
                    .accessibilityIdentifier("onboarding-done-title")
                Text(String(localized: "Vittora is ready to help you take control of your finances."))
                    .font(VTypography.body)
                    .foregroundStyle(VColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, VSpacing.xl)
            }

            VStack(spacing: VSpacing.sm) {
                onboardingSummaryRow(
                    title: String(localized: "Currency"),
                    value: vm.selectedCurrencyCode
                )
                onboardingSummaryRow(
                    title: String(localized: "First Account"),
                    value: vm.accountName
                )
                onboardingSummaryRow(
                    title: String(localized: "Account Type"),
                    value: vm.selectedAccountType.displayName
                )
            }
            .padding(VSpacing.cardPadding)
            .background(VColors.secondaryBackground)
            .cornerRadius(VSpacing.cornerRadiusCard)
            .padding(.horizontal, VSpacing.screenPadding)

            Spacer()
        }
        .accessibilityIdentifier("onboarding-complete-step")
    }

    @ViewBuilder
    private func onboardingSummaryRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(VTypography.caption1)
                .foregroundStyle(VColors.textSecondary)
            Spacer()
            Text(value)
                .font(VTypography.bodyBold)
                .foregroundStyle(VColors.textPrimary)
        }
    }
}
