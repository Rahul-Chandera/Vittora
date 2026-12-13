import SwiftUI
import VittoraCore

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(SettingsViewModel.self) private var vm
    @Environment(SyncConflictHandler.self) private var syncConflictHandler
    @Environment(SyncStatusService.self) private var syncService
    @Environment(\.dependencies) private var dependencies
    @State private var showDeleteAccountConfirm = false
    @State private var deleteConfirmationText = ""
    @State private var isDeletingAllData = false
    @State private var deleteAllDataError: String?
    @State private var showRestartAfterRecoveryReset = false
    @State private var showContactSupport = false
    @State private var showPaywall = false
    @State private var isRestoring = false
    @State private var restoreMessage: String?

    private let deleteConfirmationPhrase = String(localized: "DELETE")

    var body: some View {
        Form {
            Group {
                // Profile
                Section {
                    NavigationLink {
                        ProfileSettingsView(vm: vm)
                    } label: {
                        HStack(spacing: VSpacing.md) {
                            Circle()
                                // tertiaryBackground is white in light mode, so on a
                                // white card the avatar had no visible circle at all.
                                .fill(VColors.primary)
                                .frame(width: 52, height: 52)
                                .overlay {
                                    Text(initials(vm.userName))
                                        .font(VTypography.title3.bold())
                                        .foregroundStyle(VColors.onPrimary)
                                }
                                // Opts into the DEC-012 exemption by identifier, the
                                // way brand-mark-fab does. Measured from the audit's
                                // own element image: #FFFFFF on #3FCFA4 is 1.97:1 —
                                // the accepted brand pairing, not a new miss.
                                //
                                // Decorative: the initials repeat the name shown
                                // beside them, so nothing is lost if a reader cannot
                                // resolve the glyph. This element had no identifier,
                                // so it never claimed the exemption and tripped
                                // testSettingsSections whenever the sampler picked it.
                                .accessibilityIdentifier("brand-mark-profile-avatar")
                            VStack(alignment: .leading, spacing: 2) {
                                Text(vm.userName.isEmpty ? String(localized: "Your Name") : vm.userName)
                                    .font(VTypography.bodyBold)
                                    .foregroundStyle(VColors.textPrimary)
                                Text(String(localized: "Edit profile"))
                                    .font(VTypography.caption1)
                                    .foregroundStyle(VColors.textPrimary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(VColors.textPrimary)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 4)
                    }
                }

                // Vittora Pro -- App Review 3.1.1 requires restore to be reachable without a
                // value-event paywall trigger, so this is the manual entry point.
                if MonetizationConfiguration.isStoreKitEnabled {
                    Section {
                        Button {
                            showPaywall = true
                        } label: {
                            SettingsRow(
                                icon: "sparkles",
                                iconColor: .teal,
                                title: String(localized: "Vittora Pro"),
                                value: dependencies.purchaseService.level == .pro
                                    ? String(localized: "Active")
                                    : dependencies.purchaseService.isLaunchPromotionActive
                                        ? String(localized: "Free until \(LaunchPromotion.lastDayText)")
                                        : String(localized: "Upgrade")
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("settings-vittora-pro")

                        Button {
                            Task {
                                isRestoring = true
                                defer { isRestoring = false }
                                do {
                                    try await dependencies.purchaseService.restore()
                                    restoreMessage = dependencies.purchaseService.level == .pro
                                        ? String(localized: "Vittora Pro is restored on this device.")
                                        : String(localized: "No previous Vittora Pro purchase was found for this Apple Account.")
                                } catch {
                                    restoreMessage = error.localizedDescription
                                }
                            }
                        } label: {
                            HStack {
                                SettingsRow(
                                    icon: "arrow.clockwise",
                                    iconColor: .blue,
                                    title: String(localized: "Restore Purchases"),
                                    value: ""
                                )
                                if isRestoring { ProgressView() }
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(isRestoring)
                        .accessibilityIdentifier("settings-restore-purchases")
                    } header: {
                        VFormSectionHeader(String(localized: "Vittora Pro"))
                    }
                    .headerProminence(.increased)
                }

                // Preferences
                Section {
                    Button {
                        showContactSupport = true
                    } label: {
                        SettingsRow(icon: "envelope.fill", iconColor: .green,
                                    title: String(localized: "Contact Support"), value: "")
                    }
                    // .plain: the label supplies its own appearance. Without it macOS
                    // draws the standard AppKit button chrome behind it — a second,
                    // lighter fill around the custom one (see QuickEntryButton).
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings-contact-support")
                    NavigationLink {
                        CurrencySettingsView(vm: vm)
                    } label: {
                        SettingsRow(icon: "dollarsign.circle.fill", iconColor: .green,
                                    title: String(localized: "Currency"),
                                    value: vm.selectedCurrencyCode)
                    }
                    NavigationLink {
                        ExchangeRatesView()
                    } label: {
                        SettingsRow(icon: "arrow.left.arrow.right.circle.fill", iconColor: .teal,
                                    title: String(localized: "Exchange Rates"),
                                    value: "")
                    }
                    .accessibilityIdentifier("settings-exchange-rates")
                    NavigationLink {
                        AppearanceSettingsView(vm: vm)
                    } label: {
                        SettingsRow(icon: "paintpalette.fill", iconColor: .purple,
                                    title: String(localized: "Appearance"),
                                    value: vm.appearanceMode.displayName)
                    }
                } header: {
                    VFormSectionHeader(String(localized: "Preferences"))
                }
                .headerProminence(.increased)

                // Manage — keep title StaticTexts queryable for UI tests. Icons in
                // SettingsRow are already accessibilityHidden, so combining children
                // only produced XCTest type-mismatch ghosts (Other vs StaticText),
                // especially for the Recurring row on CI.
                // Use destination-based NavigationLink (not value-based): Settings is
                // itself pushed from MoreHubView, and value-based links mark Selected
                // without pushing when the destination registrar sits on this view.
                Section {
                    NavigationLink {
                        AccountListView()
                    } label: {
                        SettingsRow(icon: "building.columns.fill", iconColor: .blue,
                                    title: String(localized: "Accounts"), value: "")
                    }
                    .accessibilityLabel(String(localized: "Accounts"))
                    .accessibilityIdentifier("settings-manage-accounts")
                    NavigationLink {
                        CategoryListView()
                    } label: {
                        SettingsRow(icon: "tag.fill", iconColor: .pink,
                                    title: String(localized: "Categories"), value: "")
                    }
                    .accessibilityLabel(String(localized: "Categories"))
                    .accessibilityIdentifier("settings-manage-categories")
                    NavigationLink {
                        PayeeListView()
                    } label: {
                        SettingsRow(icon: "person.2.fill", iconColor: .teal,
                                    title: String(localized: "Payees"), value: "")
                    }
                    .accessibilityLabel(String(localized: "Payees"))
                    .accessibilityIdentifier("settings-manage-payees")
                    NavigationLink {
                        RecurringListView()
                    } label: {
                        SettingsRow(icon: "arrow.triangle.2.circlepath", iconColor: .indigo,
                                    title: String(localized: "Recurring"), value: "")
                    }
                    .accessibilityLabel(String(localized: "Recurring"))
                    .accessibilityIdentifier("settings-manage-recurring")
                } header: {
                    VFormSectionHeader(String(localized: "Manage"))
                }
                .headerProminence(.increased)

                // Security
                Section {
                    NavigationLink {
                        SecuritySettingsView(vm: vm)
                    } label: {
                        SettingsRow(icon: "lock.fill", iconColor: .orange,
                                    title: String(localized: "App Lock"),
                                    value: vm.isAppLockEnabled ? String(localized: "On") : String(localized: "Off"))
                    }
                    NavigationLink {
                        PrivacySearchSettingsView(vm: vm)
                    } label: {
                        SettingsRow(icon: "magnifyingglass", iconColor: .teal,
                                    title: String(localized: "Search Privacy"),
                                    value: vm.isSpotlightIndexingEnabled ? String(localized: "On") : String(localized: "Off"))
                    }
                    NavigationLink {
                        SecurityAuditLogView()
                    } label: {
                        SettingsRow(icon: "list.bullet.rectangle", iconColor: .blue,
                                    title: String(localized: "Security audit log"), value: "")
                    }
                } header: {
                    VFormSectionHeader(String(localized: "Security"))
                }
                .headerProminence(.increased)

                // Data
                Section {
                    NavigationLink {
                        SyncSettingsView(vm: vm)
                    } label: {
                        SettingsRow(icon: "icloud.fill", iconColor: .blue,
                                    title: String(localized: "iCloud Sync"),
                                    value: syncValue)
                    }
                    NavigationLink {
                        DataSettingsView()
                    } label: {
                        SettingsRow(icon: "cylinder.split.1x2.fill", iconColor: .blue,
                                    title: String(localized: "Manage Data"), value: "")
                    }
                } header: {
                    VFormSectionHeader(String(localized: "Data & Sync"))
                }
                .headerProminence(.increased)

                // Notifications
                Section {
                    NavigationLink {
                        NotificationsSettingsView(vm: vm)
                    } label: {
                        SettingsRow(icon: "bell.fill", iconColor: .red,
                                    title: String(localized: "Notifications"),
                                    value: vm.isNotificationsEnabled ? String(localized: "On") : String(localized: "Off"))
                    }
                }

                // Account deletion
                Section {
                    Button(role: .destructive) {
                        deleteConfirmationText = ""
                        showDeleteAccountConfirm = true
                    } label: {
                        SettingsRow(icon: "trash.fill", iconColor: .red,
                                    title: String(localized: "Delete All Data"),
                                    value: "")
                    }
                    // .plain: the label supplies its own appearance. Without it macOS
                    // draws the standard AppKit button chrome behind it — a second,
                    // lighter fill around the custom one (see QuickEntryButton).
                    .buttonStyle(.plain)
                    Text(String(localized: "Permanently deletes all financial data and resets the app."))
                        .font(.body)
                        .foregroundStyle(VColors.textPrimary)
                }

                // About
                Section {
                    NavigationLink {
                        AboutView(vm: vm)
                    } label: {
                        SettingsRow(icon: "info.circle.fill", iconColor: .blue,
                                    title: String(localized: "About Vittora"), value: "v\(vm.appVersion)")
                    }
                } header: {
                    VFormSectionHeader(String(localized: "About"))
                }
                .headerProminence(.increased)
            }
            .vListContentTint(.primary)
        }
        .vListSelectionTint()
        // Clearance for the floating tab bar. safeAreaPadding, not
        // safeAreaInset: an inset paints an opaque view OVER the list, and
        // rows passing behind it are sliced mid-glyph. The Appearance
        // screen's Live Preview card was cut that way, and the audit's
        // contrast sampler reads the surviving sliver as failing text.
        // Padding reserves the same space without drawing.
        //
        // The plain ScrollView screens keep their inset: removing it there
        // lets content render in the gutter below the tab bar, which the
        // audit reports as text with no accessible element.
        .safeAreaPadding(.bottom, 72)
        .navigationLinkIndicatorVisibility(.hidden)
        .tint(.primary)
        .navigationTitle(String(localized: "Settings"))
        .errorAlert(message: Binding(
            get: { vm.keychainError },
            set: { vm.keychainError = $0 }
        ))
        .sheet(isPresented: $showDeleteAccountConfirm, onDismiss: {
            deleteConfirmationText = ""
            deleteAllDataError = nil
        }) {
            deleteAllDataConfirmationSheet
        }
        .sheet(isPresented: $showContactSupport) {
            NavigationStack {
                ContactSupportView(
                    settingsVM: vm,
                    dependencies: dependencies,
                    syncService: syncService
                )
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(String(localized: "Done")) {
                            showContactSupport = false
                        }
                        .vDialogCancelButton()
                    }
                    .vDialogToolbarItem()
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(milestone: nil)
        }
        .alert(
            String(localized: "Restore Purchases"),
            isPresented: Binding(
                get: { restoreMessage != nil },
                set: { if !$0 { restoreMessage = nil } }
            )
        ) {
            Button(String(localized: "OK"), role: .cancel) { restoreMessage = nil }
        } message: {
            Text(restoreMessage ?? "")
        }
        .alert(
            String(localized: "Data Erased"),
            isPresented: $showRestartAfterRecoveryReset
        ) {
            #if os(macOS)
            Button(String(localized: "Quit Vittora")) {
                NSApp.terminate(nil)
            }
            #endif
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(String(localized: "Quit and reopen Vittora to finish leaving recovery mode with a fresh data store."))
        }
    }

    private var deleteAllDataConfirmationSheet: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Text(String(localized: "This permanently erases all financial data, removes saved settings, and resets Vittora to its initial state. This cannot be undone."))
                            .foregroundStyle(VColors.textPrimary)
                    }

                    Section(header: VFormSectionHeader(String(localized: "Confirmation"))) {
                        Text(String(localized: "Type \(deleteConfirmationPhrase) to confirm."))
                            .foregroundStyle(VColors.textSecondary)

                        TextField(deleteConfirmationPhrase, text: $deleteConfirmationText, prompt: Text(deleteConfirmationPhrase).foregroundStyle(VColors.placeholderText))
                            .vFormField()
                            // On macOS the grouped form renders the title as a
                            // redundant leading label next to the caption above.
                            .labelsHidden()
                            #if os(iOS) || os(visionOS)
                            .textInputAutocapitalization(.characters)
                            #endif
                            .autocorrectionDisabled()

                        if !deleteConfirmationText.isEmpty && !canConfirmDeleteAllData {
                            VInlineErrorText(String(localized: "The confirmation text must match exactly."))
                        }
                    }

                    // Errors must render inside the sheet: the errorAlert on the
                    // underlying SettingsView cannot present while this sheet is up,
                    // so routing failures there swallows them silently.
                    if let deleteAllDataError {
                        Section {
                            VInlineErrorText(deleteAllDataError)
                        }
                    }
                }
                .vListContentTint()
            }
            .vListSelectionTint()
            .navigationTitle(String(localized: "Delete All Data"))
            #if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) {
                        showDeleteAccountConfirm = false
                    }
                    .disabled(isDeletingAllData)
                    .vDialogCancelButton()
                }
                .vDialogToolbarItem()
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Permanently Delete"), role: .destructive) {
                        Task { await confirmDeleteAllData() }
                    }
                    .disabled(!canConfirmDeleteAllData || isDeletingAllData)
                    .vDialogConfirmButton()
                }
                .vDialogToolbarItem()
            }
        }
    }

    private var canConfirmDeleteAllData: Bool {
        deleteConfirmationText.trimmingCharacters(in: .whitespacesAndNewlines) == deleteConfirmationPhrase
    }

    private func confirmDeleteAllData() async {
        isDeletingAllData = true
        deleteAllDataError = nil
        defer { isDeletingAllData = false }

        do {
            guard try await SensitiveActionAuthenticator.confirm(
                action: .factoryReset,
                using: dependencies.biometricService
            ) else {
                return
            }
        } catch {
            deleteAllDataError = error.localizedDescription
            return
        }

        let didDelete = await deleteAllData()
        if didDelete {
            resetRuntimeStateAfterFactoryReset()
            showDeleteAccountConfirm = false
            if appState.isRecoveryMode {
                showRestartAfterRecoveryReset = true
            }
        }
    }

    private func resetRuntimeStateAfterFactoryReset() {
        // Factory reset clears persisted onboarding/security markers.
        // Reset in-memory state as well so the app immediately returns to onboarding.
        vm.resetKeychainBackedPreferencesInMemory()
        appState.isLocked = false
        appState.isAuthenticated = true
        appState.isOnboardingComplete = false
        appState.selectedTab = .dashboard
    }

    private func deleteAllData() async -> Bool {
        let service = dependencies.makeDataManagementService()
        do {
            // In recovery mode the repositories only clear the in-memory
            // container; the unopenable on-disk store must be deleted too or
            // the next launch lands straight back in recovery.
            try await service.factoryReset(alsoDestroyOnDiskStore: appState.isRecoveryMode)
            return true
        } catch {
            deleteAllDataError = error.localizedDescription
            return false
        }
    }

    private func initials(_ name: String) -> String {
        let parts = name.split(separator: " ")
        guard !parts.isEmpty else { return "V" }
        return parts.prefix(2).compactMap { $0.first }.map { String($0) }.joined().uppercased()
    }

    private var syncValue: String {
        if syncConflictHandler.hasActionableConflicts {
            return String(localized: "Review")
        }
        // Mirror the detail screen: the old preference key was never written.
        return syncService.syncState.displayText
    }
}

// MARK: - Settings Row

struct SettingsRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let icon: String
    /// Restricted to the AA-safe palette on purpose: the accessibility sweep
    /// neutralised these rows to textPrimary because raw system colours
    /// (.green/.cyan/…) miss 4.5:1 on a card. VColors.iconTint values clear it
    /// in both schemes, so the icons can be coloured again and stay compliant.
    let iconColor: VColors.IconTint
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: VSpacing.md) {
            RoundedRectangle(cornerRadius: 8)
                .fill(VColors.iconTintFill(iconColor))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: icon)
                        .font(.body.bold())
                        .foregroundStyle(VColors.iconTint(iconColor))
                        .accessibilityHidden(true)
                }
                .accessibilityHidden(true)
            // Avoid AnyLayout H→V flips: XCTest's Dynamic Type audit treats them
            // as fully unsupported font sizes even when Text uses .body/.caption.
            // Keep the chevron trailing even at XL so rows stay shorter than the
            // unobscured viewport (needed to tap Manage → Payees under large titles).
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: VSpacing.xxs) {
                    Text(title)
                        .font(VTypography.body)
                        .foregroundStyle(VColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !value.isEmpty {
                        Text(value)
                            .foregroundStyle(VColors.textPrimary)
                            .font(VTypography.caption1)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(VColors.textPrimary)
                    .accessibilityHidden(true)
            } else {
                Text(title)
                    .font(VTypography.body)
                    .foregroundStyle(VColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if !value.isEmpty {
                    Text(value)
                        .foregroundStyle(VColors.textPrimary)
                        .font(VTypography.caption1)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Image(systemName: "chevron.right")
                    .foregroundStyle(VColors.textPrimary)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}
