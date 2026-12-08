import SwiftUI
import VittoraCore

@Observable
@MainActor
final class DataManagementViewModel {
    var stats: DatabaseStats?
    var isLoading = false
    var isClearing = false
    var error: String?
    var clearScope: ClearDataScope = .transactions
    var showClearConfirm = false
    var showFactoryResetConfirm = false

    private let service: DataManagementService

    init(service: DataManagementService) {
        self.service = service
    }

    func loadStats() async {
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            stats = try await service.fetchStats()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func clearData() async {
        isClearing = true
        error = nil
        defer { isClearing = false }
        do {
            try await service.clearData(scope: clearScope)
            await loadStats()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func factoryReset(alsoDestroyOnDiskStore: Bool = false) async -> Bool {
        isClearing = true
        error = nil
        defer { isClearing = false }
        do {
            try await service.factoryReset(alsoDestroyOnDiskStore: alsoDestroyOnDiskStore)
            await loadStats()
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }

    /// Factory reset gated by device authentication; aborts on cancel or failure (SECURITY-3).
    func factoryReset(
        confirmWith biometricService: any BiometricServiceProtocol,
        alsoDestroyOnDiskStore: Bool = false
    ) async -> Bool {
        do {
            guard try await SensitiveActionAuthenticator.confirm(
                action: .factoryReset,
                using: biometricService
            ) else {
                return false
            }
        } catch {
            self.error = error.localizedDescription
            return false
        }
        return await factoryReset(alsoDestroyOnDiskStore: alsoDestroyOnDiskStore)
    }
}

struct DataManagementView: View {
    @Environment(AppState.self) private var appState
    @Environment(SettingsViewModel.self) private var settingsVM
    @Environment(\.dependencies) private var dependencies
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var vm: DataManagementViewModel?
    @AppStorage(AppUserDefaults.StandardKey.exportSchedule) private var exportScheduleRaw: String = "off"

    private var exportSchedule: SettingsViewModel.ExportSchedule {
        get { SettingsViewModel.ExportSchedule(rawValue: exportScheduleRaw) ?? .off }
    }

    var body: some View {
        Group {
            if let vm {
                content(vm)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(String(localized: "Manage Data"))
        #if os(iOS) || os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            if vm == nil { setupVM() }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private func content(_ vm: DataManagementViewModel) -> some View {
        Form {
            Group {
                // Database stats
                Section(header: VFormSectionHeader(String(localized: "Database"))) {
                    if vm.isLoading {
                        HStack { Spacer(); ProgressView(); Spacer() }
                    } else if let stats = vm.stats {
                        statRow(String(localized: "Transactions"), count: stats.transactionCount, icon: "list.bullet.rectangle.fill")
                        statRow(String(localized: "Accounts"), count: stats.accountCount, icon: "building.columns.fill")
                        statRow(String(localized: "Categories"), count: stats.categoryCount, icon: "tag.fill")
                        statRow(String(localized: "Budgets"), count: stats.budgetCount, icon: "target")
                        statRow(String(localized: "Debts"), count: stats.debtCount, icon: "hand.point.up.left.fill")
                        statRow(String(localized: "Savings Goals"), count: stats.savingsGoalCount, icon: "star.circle.fill")
                        statRow(String(localized: "Split Groups"), count: stats.splitGroupCount, icon: "person.3.fill")
                        statRow(String(localized: "Documents"), count: stats.documentCount, icon: "doc.fill")
                        let totalLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: VSpacing.xs))
                            : AnyLayout(HStackLayout())
                        totalLayout {
                            Text(String(localized: "Total records"))
                                .font(VTypography.bodyBold)
                            if !dynamicTypeSize.isAccessibilitySize {
                                Spacer()
                            }
                            Text("\(stats.totalRecords)")
                                .font(VTypography.bodyBold)
                                .foregroundStyle(VColors.textPrimary)
                        }
                    } else {
                        Button(String(localized: "Load Statistics")) {
                            Task { await vm.loadStats() }
                        }
                    }
                }
                .headerProminence(.increased)

                // Export
                Section {
                    NavigationLink {
                        ExportView()
                    } label: {
                        Label {
                            Text(String(localized: "Export as CSV"))
                        } icon: {
                            // Coloured glyph, label-coloured text. A plain Label
                            // inherits this Form's .tint(VColors.textCursor) and
                            // draws the icon black along with the text.
                            Image(systemName: "square.and.arrow.up")
                                .foregroundStyle(VColors.primary)
                        }
                    }

                    Picker(String(localized: "Automatic Export"), selection: Binding(
                        get: { exportSchedule },
                        set: { exportScheduleRaw = $0.rawValue }
                    )) {
                        ForEach(SettingsViewModel.ExportSchedule.allCases, id: \.self) { schedule in
                            Text(schedule.displayName).tag(schedule)
                        }
                    }
                } header: {
                    VFormSectionHeader(String(localized: "Export"))
                } footer: {
                    if exportSchedule != .off {
                        Text(String(localized: "Vittora will generate and share a CSV export \(exportSchedule.displayName.lowercased())."))
                            .foregroundStyle(VColors.textSecondary)
                    }
                }
                .headerProminence(.increased)

                // Clear data
                Section {
                    Text(String(localized: "Clear Data"))
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Picker(String(localized: "Clear"), selection: Bindable(vm).clearScope) {
                        ForEach(ClearDataScope.allCases.filter { $0 != .all }, id: \.self) { scope in
                            Text(scope.displayName).tag(scope)
                        }
                    }

                    Button(role: .destructive) {
                        vm.showClearConfirm = true
                    } label: {
                        if vm.isClearing {
                            HStack { ProgressView(); Text(String(localized: "Clearing…")) }
                        } else {
                            Label {
                                Text(String(localized: "Clear \(vm.clearScope.displayName)"))
                                    .foregroundStyle(VColors.textPrimary)
                            } icon: {
                                Image(systemName: "trash")
                                    .foregroundStyle(VColors.expense)
                            }
                        }
                    }
                    .disabled(vm.isClearing)
                } footer: {
                    Text(String(localized: "Permanently deletes the selected data. This cannot be undone."))
                        .foregroundStyle(VColors.textPrimary)
                }
                .headerProminence(.increased)

                // Factory reset
                Section {
                    Button(role: .destructive) {
                        vm.showFactoryResetConfirm = true
                    } label: {
                        Label {
                            Text(String(localized: "Factory Reset"))
                                .foregroundStyle(VColors.textPrimary)
                        } icon: {
                            Image(systemName: "arrow.counterclockwise")
                                .foregroundStyle(VColors.expense)
                        }
                    }
                    .disabled(vm.isClearing)
                } footer: {
                    Text(String(localized: "Deletes ALL data including accounts and categories, and resets onboarding."))
                        .foregroundStyle(VColors.textPrimary)
                }

                if let error = vm.error {
                    Section {
                        HStack(spacing: VSpacing.sm) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(VColors.expense)
                            Text(error)
                                .font(VTypography.caption1)
                        }
                    }
                }
            }
            .vListContentTint()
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
        .tint(VColors.textCursor)
        .refreshable { await vm.loadStats() }
        .alert(
            String(localized: "Clear \(vm.clearScope.displayName)?"),
            isPresented: Bindable(vm).showClearConfirm
        ) {
            Button(String(localized: "Delete \(vm.clearScope.displayName)"), role: .destructive) {
                Task { await vm.clearData() }
            }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            Text(String(localized: "This will permanently delete all \(vm.clearScope.displayName.lowercased()). This cannot be undone."))
        }
        .alert(
            String(localized: "Factory Reset?"),
            isPresented: Bindable(vm).showFactoryResetConfirm
        ) {
            Button(String(localized: "Reset Everything"), role: .destructive) {
                Task {
                    let didReset = await vm.factoryReset(
                        confirmWith: dependencies.biometricService,
                        alsoDestroyOnDiskStore: appState.isRecoveryMode
                    )
                    if didReset {
                        resetRuntimeStateAfterFactoryReset()
                    }
                }
            }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            Text(String(localized: "This will permanently erase ALL your data and reset the app to its initial state. This cannot be undone."))
        }
    }

    // MARK: - Helpers

    private func statRow(_ label: String, count: Int, icon: String) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: VSpacing.xs))
            : AnyLayout(HStackLayout())
        return layout {
            HStack(spacing: VSpacing.sm) {
                // Brand colour, not the label colour. The HStack used to carry
                // one .foregroundStyle(.primary) for both, which made the icon
                // black — the row's meaning is in the label, so the glyph can
                // carry colour without hurting legibility.
                Image(systemName: icon)
                    .foregroundStyle(VColors.primary)
                    .accessibilityHidden(true)
                Text(label)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer()
            }
            Text("\(count)")
                .foregroundStyle(.primary)
                .font(VTypography.body)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(count)")
    }

    private func setupVM() {
        vm = DataManagementViewModel(service: dependencies.makeDataManagementService())
        Task { await vm?.loadStats() }
    }

    private func resetRuntimeStateAfterFactoryReset() {
        settingsVM.resetKeychainBackedPreferencesInMemory()
        appState.isLocked = false
        appState.isAuthenticated = true
        appState.isOnboardingComplete = false
        appState.selectedTab = .dashboard
    }
}
