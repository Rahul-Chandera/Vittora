import SwiftUI
import VittoraCore

struct SplitGroupFormView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dependencies) private var dependencies
    @Environment(\.dismiss) private var dismiss
    @Environment(\.currencyCode) private var mainCurrencyCode

    @State private var groupName = ""
    @State private var selectedMemberIDs: Set<UUID> = []
    @State private var currencyCode: String?
    @State private var allPayees: [PayeeEntity] = []
    @State private var isSaving = false
    @State private var error: String?

    /// If editing an existing group
    let existingGroup: SplitGroup?
    let onSaved: () -> Void

    init(existingGroup: SplitGroup? = nil, onSaved: @escaping () -> Void) {
        self.existingGroup = existingGroup
        self.onSaved = onSaved
    }

    private var canSave: Bool {
        groupName.trimmingCharacters(in: .whitespaces).count >= 2 && selectedMemberIDs.count >= 2
    }

    private var navigationTitle: String {
        existingGroup == nil
            ? String(localized: "New Group")
            : String(localized: "Edit Group")
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        TextField(
                            "",
                            text: $groupName,
                            prompt: Text(String(localized: "Group name"))
                                .foregroundStyle(VColors.placeholderText)
                        )
                            .vFormField()
                            .accessibilityLabel(String(localized: "Group name"))
                    } header: {
                        VFormSectionHeader(String(localized: "Group Name"))
                            .font(.headline)
                            .foregroundStyle(.primary)
                    }
                    .headerProminence(.increased)

                    Section {
                        ForEach(allPayees) { payee in
                            Button {
                                if selectedMemberIDs.contains(payee.id) {
                                    selectedMemberIDs.remove(payee.id)
                                } else {
                                    selectedMemberIDs.insert(payee.id)
                                }
                            } label: {
                                HStack {
                                    Image(systemName: selectedMemberIDs.contains(payee.id)
                                          ? "checkmark.circle.fill"
                                          : "circle")
                                        .foregroundStyle(VColors.textPrimary)
                                    Text(payee.name)
                                        .foregroundStyle(VColors.textPrimary)
                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        if selectedMemberIDs.count < 2 {
                            HStack(alignment: .firstTextBaseline, spacing: VSpacing.xs) {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .accessibilityHidden(true)
                                Text(String(localized: "Select at least 2 members."))
                                    .font(VTypography.bodyBold)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .foregroundStyle(.primary)
                            .accessibilityElement(children: .combine)
                        }
                    } header: {
                        VFormSectionHeader(String(localized: "Members (\(selectedMemberIDs.count) selected)"))
                            .font(.headline)
                            .foregroundStyle(.primary)
                    }
                    .headerProminence(.increased)

                    Section {
                        if existingGroup == nil {
                            SplitCurrencyPicker(
                                title: String(localized: "Settle in"),
                                selection: Binding(
                                    get: { currencyCode ?? mainCurrencyCode },
                                    set: { currencyCode = $0 }
                                )
                            )
                        } else {
                            LabeledContent(
                                String(localized: "Settle in"),
                                value: SplitCurrencyPicker.displayName(existingGroup?.currencyCode ?? mainCurrencyCode)
                            )
                        }
                    } header: {
                        VFormSectionHeader(String(localized: "Currency"))
                            .font(.headline)
                            .foregroundStyle(.primary)
                    } footer: {
                        // The system footer grey only nearly passes the contrast audit.
                        Text(String(localized: "Balances are worked out in this currency. Expenses paid in another currency are converted at the rate you enter with each one."))
                            .foregroundStyle(VColors.textSecondary)
                    }
                    .headerProminence(.increased)

                    if let error {
                        Section {
                            VInlineErrorText(error)
                        }
                    }
                }
                .vListContentTint()
            }
            .vListSelectionTint()
            .tint(VColors.textCursor)
            .navigationTitle(navigationTitle)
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
                        guard canSave, !isSaving else { return }
                        Task { await save() }
                    }
                    .accessibilityRespondsToUserInteraction(canSave && !isSaving)
                    // Actually disabled, not just inert on tap. af8b34c8 removed
                    // .disabled() because SwiftUI dims to ~30% opacity and that
                    // fails the contrast audit; an explicit colour keeps the
                    // affordance AND passes at 5.07:1.
                    .disabled(!canSave || isSaving)
                    .vDialogConfirmButton()
                }
                .vDialogToolbarItem()
            }
        }
        .task {
            do {
                allPayees = try await dependencies.payeeRepository.fetchAll()
            } catch {
                self.error = error.localizedDescription
            }
            if let existing = existingGroup {
                groupName = existing.name
                selectedMemberIDs = Set(existing.memberIDs)
            }
        }
        .onChange(of: error) { _, newValue in
            if let msg = newValue {
                AccessibilityNotification.Announcement(AttributedString(msg)).post()
            }
        }
    }

    private func save() async {
        isSaving = true
        error = nil
        let useCase = CreateSplitGroupUseCase(splitGroupRepository: dependencies.splitGroupRepository)
        do {
            if let existing = existingGroup {
                _ = try await useCase.executeUpdate(
                    group: existing,
                    name: groupName,
                    memberIDs: Array(selectedMemberIDs)
                )
            } else {
                _ = try await useCase.execute(
                    name: groupName,
                    memberIDs: Array(selectedMemberIDs),
                    currencyCode: currencyCode ?? mainCurrencyCode
                )
            }
            appState.notifyChanged(.splits)
            onSaved()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
        isSaving = false
    }
}
