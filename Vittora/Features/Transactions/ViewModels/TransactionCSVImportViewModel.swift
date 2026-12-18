import Foundation
import Observation
import VittoraCore

@Observable
@MainActor
final class TransactionCSVImportViewModel {
    private let importUseCase: ImportTransactionsFromCSVUseCase
    private let fetchAccountsUseCase: FetchAccountsUseCase

    var profile: CSVImportProfile = .generic
    var selectedAccountID: UUID?
    var accounts: [AccountEntity] = []
    var preview: CSVImportPreview?
    var csvData: Data?
    var fileName: String?
    var result: CSVImportResult?
    var isLoading = false
    var error: String?
    /// For a password-protected PDF statement; never stored beyond this screen.
    var pdfPassword = ""
    var needsPassword = false

    init(
        importUseCase: ImportTransactionsFromCSVUseCase,
        fetchAccountsUseCase: FetchAccountsUseCase
    ) {
        self.importUseCase = importUseCase
        self.fetchAccountsUseCase = fetchAccountsUseCase
    }

    var canImport: Bool {
        selectedAccountID != nil && preview != nil && !(preview?.rows.isEmpty ?? true) && !isLoading
    }

    func loadAccounts() async {
        do {
            accounts = try await fetchAccountsUseCase.execute()
            if selectedAccountID == nil {
                selectedAccountID = accounts.first?.id
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    func loadCSV(data: Data, fileName: String) async {
        csvData = data
        self.fileName = fileName
        pdfPassword = ""
        needsPassword = false
        // OFX, QIF and PDF files say what they are. Spreadsheets come from banks'
        // statement pages. Other files keep the chosen profile, unless it is one of the
        // file-type ones, which cannot read them.
        let fileExtension = (fileName as NSString).pathExtension.lowercased()
        let fileTypeProfiles: [CSVImportProfile] = [.ofx, .qif, .pdf]
        if let profile = CSVImportProfile.forFileExtension(fileExtension) {
            self.profile = profile
        } else if ["xlsx", "xls"].contains(fileExtension), profile == .generic || fileTypeProfiles.contains(profile) {
            profile = .bankStatement
        } else if fileTypeProfiles.contains(profile) {
            profile = .generic
        }
        result = nil
        await refreshPreview()
    }

    func refreshPreview() async {
        guard let csvData else {
            preview = nil
            return
        }
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            preview = try importUseCase.preview(csvData: csvData, profile: profile, password: pdfPassword)
            needsPassword = false
        } catch CSVImportError.passwordRequired {
            // Asked for inline, not as an error.
            preview = nil
            needsPassword = true
        } catch {
            preview = nil
            if case CSVImportError.wrongPassword = error { needsPassword = true }
            self.error = error.localizedDescription
        }
    }

    func importTransactions(currencyCode: String) async -> Bool {
        guard let csvData, let accountID = selectedAccountID else {
            error = String(localized: "Choose an account before importing.")
            return false
        }

        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            result = try await importUseCase.execute(
                csvData: csvData,
                profile: profile,
                accountID: accountID,
                currencyCode: currencyCode,
                password: pdfPassword
            )
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }
}
