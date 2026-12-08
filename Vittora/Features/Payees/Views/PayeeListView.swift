import SwiftUI
import VittoraCore

struct PayeeListView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dependencies) private var dependencies
    @State private var viewModel: PayeeListViewModel?
    @State private var showAddPayee = false
    @State private var showingDeleteAlert = false
    @State private var payeeToDelete: UUID?
    @State private var linkedCountToDelete = 0

    var body: some View {
        Group {
            if let vm = viewModel {
                content(vm: vm)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(String(localized: "Payees"))
        .toolbar {
            if let vm = viewModel {
                ToolbarItem(placement: .automatic) {
                    importContactsButton(vm: vm)
                }
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddPayee = true
                } label: {
                    Label(String(localized: "Add payee"), systemImage: VIcons.Actions.add)
                }
                .accessibilityLabel(String(localized: "Add payee"))
                .accessibilityHint(String(localized: "Opens the payee form"))
                .accessibilityIdentifier("payee-add-button")
            }
        }
        .sheet(isPresented: $showAddPayee) {
            if let vm = viewModel {
                NavigationStack {
                    PayeeFormView(onSave: {
                        Task { await vm.loadPayees() }
                    })
                }
            }
        }
        .alert(String(localized: "Delete Payee"), isPresented: $showingDeleteAlert) {
            Button(String(localized: "Delete"), role: .destructive) {
                if let id = payeeToDelete, let vm = viewModel {
                    Task {
                        if await vm.deletePayee(id: id) {
                            appState.notifyChanged(.payees)
                        }
                    }
                }
            }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            if linkedCountToDelete > 0 {
                Text(String(localized: "This payee is used by \(linkedCountToDelete) transactions. They'll stay, without a payee."))
            } else {
                Text(String(localized: "Are you sure you want to delete this payee?"))
            }
        }
        .alert(
            String(localized: "Contacts Imported"),
            isPresented: Binding(
                get: { viewModel?.importSummary != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel?.clearImportSummary()
                    }
                }
            )
        ) {
            Button(String(localized: "OK")) {
                viewModel?.clearImportSummary()
            }
        } message: {
            Text(viewModel?.importSummaryMessage ?? "")
        }
        .task {
            await setupViewModel()
        }
        .task(id: appState.refreshVersion(for: .payees)) {
            guard viewModel != nil, appState.refreshVersion(for: .payees) > 0 else { return }
            await viewModel?.loadPayees()
        }
    }

    /// The confirmation says how many transactions will lose the payee, so the
    /// count is read before it is shown.
    private func confirmDelete(_ id: UUID) {
        Task {
            linkedCountToDelete = await viewModel?.linkedTransactionCount(for: id) ?? 0
            payeeToDelete = id
            showingDeleteAlert = true
        }
    }

    @MainActor
    private func setupViewModel() async {
        guard viewModel == nil else { return }
        let vm = dependencies.makePayeeListViewModel()
        viewModel = vm
        await vm.loadPayees()
    }

    @ViewBuilder
    private func content(vm: PayeeListViewModel) -> some View {
        Group {
            if vm.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if vm.payees.isEmpty {
                emptyState(vm: vm)
            } else {
                payeeList(vm: vm)
            }
        }
        .errorAlert(message: Binding(
            get: { vm.error },
            set: { vm.error = $0 }
        ))
    }

    private func emptyState(vm: PayeeListViewModel) -> some View {
        VStack(spacing: VSpacing.md) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 48))
                .foregroundColor(VColors.textTertiary)
            Text(String(localized: "No Payees"))
                .font(VTypography.title3)
                .foregroundColor(VColors.textPrimary)
            Text(String(localized: "Add payees to track who you pay or receive money from."))
                .font(VTypography.body)
                .foregroundColor(VColors.textSecondary)
                .multilineTextAlignment(.center)
            Button(String(localized: "Add Payee")) { showAddPayee = true }
                .buttonStyle(.borderedProminent)
                .tint(VColors.primary)
            Button {
                Task { await vm.importContacts() }
            } label: {
                if vm.isImportingContacts {
                    ProgressView()
                } else {
                    Text(String(localized: "Import from Contacts"))
                }
            }
            .buttonStyle(.bordered)
            .disabled(vm.isImportingContacts)
        }
        .padding(VSpacing.screenPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func payeeList(vm: PayeeListViewModel) -> some View {
        List {
            Group {
                if !vm.frequentSectionPayees.isEmpty {
                    Section {
                        payeeRows(for: vm.frequentSectionPayees)
                    } header: {
                        VFormSectionHeader(String(localized: "Frequent"))
                            .foregroundStyle(VColors.textPrimary)
                    }
                }

                ForEach(vm.sectionedPayees, id: \.letter) { section in
                    Section {
                        payeeRows(for: section.payees)
                    } header: {
                        Text(section.letter)
                            .foregroundStyle(VColors.textPrimary)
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
        .searchable(text: Binding(
            get: { vm.searchQuery },
            set: { vm.searchQuery = $0 }
        ), prompt: "Search payees")
        .refreshable { await vm.loadPayees() }
    }

    @ViewBuilder
    private func payeeRows(for payees: [PayeeEntity]) -> some View {
        ForEach(payees) { payee in
            NavigationLink {
                PayeeDetailView(payeeID: payee.id)
            } label: {
                PayeeRowView(payee: payee)
            }
            .contextMenu {
                NavigationLink {
                    PayeeDetailView(payeeID: payee.id)
                } label: {
                    Label(String(localized: "Edit"), systemImage: "pencil")
                }
                Button(role: .destructive) {
                    confirmDelete(payee.id)
                } label: {
                    Label(String(localized: "Delete"), systemImage: "trash")
                }
            }
            .swipeActions(edge: .trailing) {
                Button(role: .destructive) {
                    confirmDelete(payee.id)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
                    // role: .destructive alone is not enough — the NavigationStack tint in
                    // AppTabView.contentStack repaints swipe actions, so the red is explicit.
                    .tint(.red)
            }
        }
    }

    @ViewBuilder
    private func importContactsButton(vm: PayeeListViewModel) -> some View {
        Button {
            Task { await vm.importContacts() }
        } label: {
            #if os(macOS)
            if vm.isImportingContacts {
                ProgressView()
                    .controlSize(.small)
            } else {
                Label(String(localized: "Import"), systemImage: "person.crop.circle.badge.plus")
            }
            #else
            if vm.isImportingContacts {
                ProgressView()
            } else {
                Image(systemName: "person.crop.circle.badge.plus")
            }
            #endif
        }
        .disabled(vm.isImportingContacts)
        .help(String(localized: "Import from Contacts"))
    }
}

#Preview {
    NavigationStack {
        PayeeListView()
    }
}
