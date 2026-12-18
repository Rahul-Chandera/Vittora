import SwiftUI
import VittoraCore

/// Compact inline sync indicator — shown in navigation bars.
struct SyncStatusView: View {
    @Environment(SyncStatusService.self) private var syncService
    @Environment(SyncConflictHandler.self) private var syncConflictHandler

    var body: some View {
        HStack(spacing: 4) {
            Group {
                if syncService.syncState == .syncing {
                    ProgressView()
                        .scaleEffect(0.7)
                        .tint(iconColor)
                } else {
                    Image(systemName: iconName)
                        .font(.caption)
                        .foregroundStyle(iconColor)
                }
            }
            .frame(width: 16)

            Text(statusText)
                .font(VTypography.caption2)
                .foregroundStyle(iconColor)
        }
        #if os(macOS)
        // The macOS toolbar wraps this in a bezel that hugs the content;
        // without inner padding the icon and text touch the capsule edges.
        .padding(.horizontal, VSpacing.xs)
        .padding(.vertical, 2)
        #endif
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "Sync status: \(statusText)"))
    }

    private var needsConflictReview: Bool {
        syncConflictHandler.hasActionableConflicts && syncService.syncState != .syncing
    }

    private var statusText: String {
        needsConflictReview ? String(localized: "Review") : syncService.syncState.displayText
    }

    private var iconName: String {
        needsConflictReview ? "exclamationmark.arrow.trianglehead.2.clockwise.rotate.90" : syncService.syncState.systemImage
    }

    private var iconColor: Color {
        .primary
    }
}

/// Full-page sync detail — used in SyncSettingsView.
struct SyncDetailView: View {
    @Environment(SyncStatusService.self) private var syncService
    @Environment(SyncConflictHandler.self) private var syncConflictHandler
    @Environment(\.dependencies) private var dependencies
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isReconciling = false
    @State private var reconcileMessage: String?
    @State private var showReconcileResult = false

    var body: some View {
        Form {
            Group {
                Section {
                    HStack {
                        SyncStatusView()
                        Spacer()
                        Button(String(localized: "Refresh")) {
                            Task { await syncService.checkiCloudStatus() }
                        }
                        .font(.body)
                        .foregroundStyle(VColors.textPrimary)
                        .frame(minWidth: 44, minHeight: 44)
                    }

                    HStack {
                        Text(String(localized: "Last synced"))
                        Spacer()
                        Text(syncService.lastSyncFormatted)
                            .foregroundStyle(VColors.textPrimary)
                    }

                    HStack {
                        Text(String(localized: "iCloud account"))
                        Spacer()
                        Text(syncService.iCloudAccountAvailable
                             ? String(localized: "Connected")
                             : String(localized: "Not signed in"))
                            .foregroundStyle(VColors.textPrimary)
                    }

                    if !syncService.iCloudAccountAvailable {
                        Text(String(localized: "Your data stays on this device. Sign in to iCloud in Settings to sync across devices."))
                            .font(VTypography.caption1)
                            .foregroundStyle(VColors.textPrimary)
                    }
                } header: {
                    VFormSectionHeader(String(localized: "Status"))
                }
                .headerProminence(.increased)

                if case .error(let msg) = syncService.syncState {
                    Section {
                        HStack(spacing: VSpacing.sm) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(VColors.expense)
                            Text(msg)
                                .font(VTypography.caption1)
                                .foregroundStyle(VColors.textPrimary)
                        }
                    } header: {
                        VFormSectionHeader(String(localized: "Error"))
                    }
                    .headerProminence(.increased)
                }

                Section {
                    VStack(alignment: .leading, spacing: VSpacing.sm) {
                        Text(String(localized: "CloudKit resolves conflicts automatically"))
                            .font(VTypography.bodyBold)
                            .foregroundStyle(VColors.textPrimary)
                        Text(String(localized: "When iCloud detects a merge conflict it applies its own last-writer-wins strategy. Vittora logs each event here. When modification timestamps are close together or unavailable, the outcome is shown as ambiguous."))
                            .font(VTypography.body)
                            .foregroundStyle(VColors.textPrimary)
                        Text(String(localized: "The conflict log keeps the 20 most recent events. Conflicts within 60 seconds of each other are flagged as ambiguous due to possible clock skew."))
                            .font(.body)
                            .foregroundStyle(VColors.textPrimary)
                    }
                    .padding(.vertical, 2)
                } header: {
                    VFormSectionHeader(String(localized: "Conflict Handling"))
                }
                .headerProminence(.increased)

                Section {
                    if syncConflictHandler.recentConflicts.isEmpty {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: "No recent sync conflicts"))
                                    .font(VTypography.bodyBold)
                                    .foregroundStyle(VColors.textPrimary)
                                Text(String(localized: "Recent iCloud merges have completed without any logged conflicts."))
                                    .font(VTypography.body)
                                    .foregroundStyle(VColors.textPrimary)
                            }
                        } icon: {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundStyle(VColors.textPrimary)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 4)
                    } else {
                        Text(conflictSummaryText)
                            .font(VTypography.caption1)
                            .foregroundStyle(VColors.textSecondary)

                        ForEach(syncConflictHandler.recentConflicts) { conflict in
                            SyncConflictReviewRow(conflict: conflict)
                        }

                        Button(role: .destructive) {
                            if reduceMotion {
                                syncConflictHandler.clearLog()
                            } else {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    syncConflictHandler.clearLog()
                                }
                            }
                        } label: {
                            Label(String(localized: "Clear Reviewed Conflicts"), systemImage: "trash")
                        }
                    }
                    Text(String(localized: "The current CloudKit integration logs timestamps and outcomes for automatic resolutions. More detailed record snapshots can be added later without changing this review flow."))
                        .foregroundStyle(VColors.textPrimary)
                } header: {
                    VFormSectionHeader(String(localized: "Conflict Review"))
                }
                .headerProminence(.increased)

                Section {
                    Button {
                        Task { await reconcileBalances() }
                    } label: {
                        HStack {
                            Label(String(localized: "Repair Account Balances"), systemImage: "checkmark.gobackward")
                                .foregroundStyle(VColors.textPrimary)
                            Spacer()
                            if isReconciling {
                                ProgressView().scaleEffect(0.8)
                            }
                        }
                    }
                    .disabled(isReconciling)
                } header: {
                    VFormSectionHeader(String(localized: "Balance Reconciliation"))
                } footer: {
                    Text(String(localized: "Recomputes each account's balance from its opening balance and transaction history, then repairs any drift. Accounts that use transfers are skipped for now."))
                        .foregroundStyle(VColors.textSecondary)
                }

                Section {
                    Text(String(localized: "Vittora uses CloudKit to automatically sync your data across all your Apple devices signed into the same iCloud account. No manual steps needed."))
                        .font(VTypography.caption1)
                        .foregroundStyle(VColors.textSecondary)
                } header: {
                    VFormSectionHeader(String(localized: "About iCloud Sync"))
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
        .navigationTitle(String(localized: "iCloud Sync"))
        #if os(iOS) || os(visionOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .alert(String(localized: "Balance Reconciliation"), isPresented: $showReconcileResult) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(reconcileMessage ?? "")
        }
    }

    private func reconcileBalances() async {
        isReconciling = true
        defer { isReconciling = false }

        let useCase = ReconcileAccountBalanceUseCase(
            accountRepository: dependencies.accountRepository,
            transactionRepository: dependencies.transactionRepository
        )
        do {
            let repaired = try await useCase.repair()
            reconcileMessage = repaired.isEmpty
                ? String(localized: "All account balances are already reconciled.")
                : String(localized: "Repaired \(repaired.count) account balances.")
        } catch {
            reconcileMessage = String(localized: "Reconciliation failed: \(error.localizedDescription)")
        }
        showReconcileResult = true
    }

    private var conflictSummaryText: String {
        let actionableCount = syncConflictHandler.actionableConflicts.count
        let informationalCount = syncConflictHandler.recentConflicts.count - actionableCount
        if actionableCount > 0 {
            return String(
                localized: "\(actionableCount) sync events need review. \(informationalCount) were auto-resolved."
            )
        }
        return String(localized: "\(informationalCount) recent sync events were resolved automatically.")
    }
}

private struct SyncConflictReviewRow: View {
    let conflict: SyncConflict

    var body: some View {
        VStack(alignment: .leading, spacing: VSpacing.sm) {
            HStack(alignment: .top, spacing: VSpacing.sm) {
                Image(systemName: resolutionIcon)
                    .foregroundStyle(resolutionColor)
                    .font(.headline)

                VStack(alignment: .leading, spacing: 2) {
                    Text(conflict.entityType)
                        .font(VTypography.bodyBold)
                        .foregroundStyle(VColors.textPrimary)
                    Text(resolutionTitle)
                        .font(VTypography.caption1)
                        .foregroundStyle(resolutionColor)
                }

                Spacer()

                if let entityID = conflict.entityID {
                    Text(shortID(for: entityID))
                        .font(VTypography.caption2)
                        .foregroundStyle(VColors.textTertiary)
                }
            }

            Text(conflict.description)
                .font(VTypography.caption1)
                .foregroundStyle(VColors.textSecondary)

            VStack(alignment: .leading, spacing: 6) {
                metadataRow(
                    title: String(localized: "Detected"),
                    value: conflict.detectedAt.formatted(date: .abbreviated, time: .shortened),
                    isHighlighted: false
                )
                if let local = conflict.localModifiedAt {
                    metadataRow(
                        title: String(localized: "Local modified"),
                        value: local.formatted(date: .abbreviated, time: .shortened),
                        isHighlighted: conflict.resolution == .keepLocal
                    )
                }
                if let remote = conflict.remoteModifiedAt {
                    metadataRow(
                        title: String(localized: "Remote modified"),
                        value: remote.formatted(date: .abbreviated, time: .shortened),
                        isHighlighted: conflict.resolution == .keepRemote
                    )
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var resolutionTitle: String {
        switch conflict.resolution {
        case .keepLocal:
            String(localized: "Local version kept")
        case .keepRemote:
            String(localized: "Remote version kept")
        case .ambiguous:
            String(localized: "System applied LWW (outcome ambiguous)")
        case .cloudKitAutoResolved:
            String(localized: "CloudKit merged changes automatically")
        case .integrityViolation:
            String(localized: "Integrity check — review this record")
        }
    }

    private var resolutionIcon: String {
        switch conflict.resolution {
        case .keepLocal:
            "iphone.and.arrow.forward"
        case .keepRemote:
            "icloud.and.arrow.down"
        case .ambiguous:
            "questionmark.circle"
        case .cloudKitAutoResolved:
            "arrow.triangle.merge"
        case .integrityViolation:
            "exclamationmark.shield.fill"
        }
    }

    private var resolutionColor: Color {
        switch conflict.resolution {
        case .keepLocal:
            VColors.primary
        case .keepRemote:
            VColors.warning
        case .ambiguous:
            VColors.textSecondary
        case .cloudKitAutoResolved:
            VColors.warning
        case .integrityViolation:
            VColors.expense
        }
    }

    @ViewBuilder
    private func metadataRow(title: String, value: String, isHighlighted: Bool) -> some View {
        HStack {
            Text(title)
                .font(VTypography.caption2)
                .foregroundStyle(VColors.textTertiary)
            Spacer()
            Text(value)
                .font(VTypography.caption1)
                .foregroundStyle(isHighlighted ? resolutionColor : VColors.textSecondary)
        }
        .padding(.horizontal, VSpacing.sm)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: VSpacing.cornerRadiusSM)
                .fill(isHighlighted ? resolutionColor.opacity(0.12) : VColors.tertiaryBackground)
        )
    }

    private func shortID(for id: UUID) -> String {
        let raw = id.uuidString
        return String(raw.prefix(8)).uppercased()
    }
}
