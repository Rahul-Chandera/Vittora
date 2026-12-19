import XCTest

/// 1.9.1: "Import a statement" on the empty Transactions screen. Before it, the
/// only way into import was the list's overflow menu, which an empty list does
/// not have.
///
/// The statement reaches "Choose File" through the debug-only fixture hook
/// (`UITestImportFixture`), the same path a picked file takes after the picker.
final class EmptyStateImportUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDownWithError() throws {
        app?.terminate()
        UITestSupport.resetPersistedAppLockStateFromTearDown()
        app = nil
    }

    private static var fixturesDirectory: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures")
    }

    @MainActor
    private func launch(seedAccounts: Bool, fixture: String? = nil, extraArguments: [String] = []) throws {
        let locks = extraArguments.contains("--ui-test-app-lock")
        app.launchArguments = ["--uitesting", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
            + (locks ? [] : ["--ui-test-reset-app-lock"])
            + (seedAccounts ? ["--ui-test-seed-transfers"] : [])
            + extraArguments
        app.launchEnvironment["UITEST_INITIAL_TAB"] = "transactions"
        if let fixture {
            let data = try Data(contentsOf: Self.fixturesDirectory.appendingPathComponent(fixture))
            app.launchEnvironment["UITEST_IMPORT_FIXTURE_BASE64"] = data.base64EncodedString()
            app.launchEnvironment["UITEST_IMPORT_FIXTURE_NAME"] = fixture
        }
        app.launch()
        let ready = UITestSupport.waitForContentRoot(in: app, timeout: 20)
        XCTAssertTrue(ready)
    }

    /// By its title: the empty state's own identifier is masked by the list root's.
    private var emptyState: XCUIElement { app.staticTexts["No transactions"].firstMatch }
    private var importButton: XCUIElement { app.buttons["transaction-empty-import"].firstMatch }

    @MainActor
    private func openImportFromEmptyState() {
        XCTAssertTrue(emptyState.waitForExistence(timeout: 15), "empty Transactions screen never appeared")
        // Manual entry stays the main action.
        XCTAssertTrue(app.buttons["Add Transaction"].firstMatch.exists, "Add Transaction is gone from the empty state")
        XCTAssertTrue(importButton.exists, "no Import a statement on the empty state")
        XCTAssertEqual(importButton.label, "Import a statement")
        importButton.tap()
        XCTAssertTrue(app.buttons["csv-import-profile-picker"].firstMatch.waitForExistence(timeout: 10),
                      "the import sheet did not open")
    }

    @MainActor
    private func chooseBankStatementAndLoadFixture() {
        app.buttons["csv-import-profile-picker"].firstMatch.tap()
        let bankStatement = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Excel")).firstMatch
        XCTAssertTrue(bankStatement.waitForExistence(timeout: 10))
        bankStatement.tap()
        app.buttons["csv-import-choose-file"].firstMatch.tap()
    }

    @MainActor
    private func cancelImport() {
        let cancel = app.navigationBars["Import Transactions"].buttons["Cancel"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(UITestSupport.waitForDisappearance(app.buttons["csv-import-profile-picker"].firstMatch, timeout: 10))
    }

    /// No accounts: the sheet says to add one and offers no Import. Cancel leaves
    /// the ledger empty.
    @MainActor
    func testWithoutAccountsImportAsksForAnAccountFirst() throws {
        try launch(seedAccounts: false, fixture: "vittora-demo-us.csv")
        openImportFromEmptyState()
        XCTAssertTrue(app.staticTexts["Add an account before importing transactions."].waitForExistence(timeout: 10))
        chooseBankStatementAndLoadFixture()
        XCTAssertTrue(app.staticTexts["Bean Street Coffee"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.navigationBars["Import Transactions"].buttons["Import"].exists,
                       "Import must not be offered without an account to import into")
        cancelImport()
        XCTAssertTrue(emptyState.waitForExistence(timeout: 10), "cancelling wrote something")
    }

    /// With accounts: a full preview, then Cancel writes nothing.
    @MainActor
    func testPreviewThenCancelWritesNothing() throws {
        try launch(seedAccounts: true, fixture: "vittora-demo-us.csv")
        openImportFromEmptyState()
        chooseBankStatementAndLoadFixture()
        for payee in ["Bean Street Coffee", "Green Basket Market", "Metro Transit Card", "Elm Street Pharmacy"] {
            let row = app.staticTexts[payee].firstMatch
            // The last rows sit below the fold on a 6.3" iPhone.
            if !row.waitForExistence(timeout: 5) { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(row.waitForExistence(timeout: 5), "\(payee) missing from the preview")
        }
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label == %@", "Bean Street Coffee")).count, 2)
        XCTAssertTrue(app.navigationBars["Import Transactions"].buttons["Import"].exists)
        cancelImport()
        XCTAssertTrue(emptyState.waitForExistence(timeout: 10), "cancelling wrote something")
        XCTAssertTrue(UITestSupport.waitForTransactionRowCount(in: app, 0, timeout: 3))
    }

    /// A row that cannot be read is counted and skipped, never guessed; importing
    /// the same statement twice adds nothing the second time.
    @MainActor
    func testInvalidRowsAreSkippedAndASecondImportAddsNoDuplicates() throws {
        try launch(seedAccounts: true, fixture: "empty-import-mixed.csv")
        openImportFromEmptyState()
        chooseBankStatementAndLoadFixture()
        XCTAssertTrue(app.staticTexts["Bean Street Coffee"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Skipped rows"].exists, "the unreadable row was not reported")
        XCTAssertFalse(app.staticTexts["Unreadable Row"].exists, "an unreadable row reached the preview")

        app.navigationBars["Import Transactions"].buttons["Import"].tap()
        XCTAssertTrue(UITestSupport.waitForTransactionRowCount(in: app, 3, timeout: 15), "three valid rows should land")
        let titledByPayee = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Green Basket Market")).firstMatch
        XCTAssertTrue(titledByPayee.waitForExistence(timeout: 5), "imported rows should be titled by payee, not \"Transaction\"")

        // Again, now from the list's own menu: every row is a duplicate.
        app.buttons["transaction-overflow-menu"].firstMatch.tap()
        app.buttons["transaction-csv-import"].firstMatch.tap()
        XCTAssertTrue(app.buttons["csv-import-profile-picker"].firstMatch.waitForExistence(timeout: 10))
        chooseBankStatementAndLoadFixture()
        XCTAssertTrue(app.staticTexts["Bean Street Coffee"].firstMatch.waitForExistence(timeout: 10))
        app.navigationBars["Import Transactions"].buttons["Import"].tap()
        XCTAssertTrue(UITestSupport.waitForDisappearance(app.buttons["csv-import-profile-picker"].firstMatch, timeout: 10))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        let unchanged = UITestSupport.waitForTransactionRowCount(in: app, 3, timeout: 5)
        XCTAssertTrue(unchanged, "a second import added duplicates")
    }

    /// The preview holds statement rows, so it must not outlive the app lock.
    @MainActor
    func testLockHidesTheImportPreview() throws {
        #if !os(iOS)
        throw XCTSkip("App lock background UI test runs on iOS Simulator only")
        #else
        try launch(seedAccounts: true, fixture: "vittora-demo-us.csv", extraArguments: ["--ui-test-app-lock"])
        openImportFromEmptyState()
        chooseBankStatementAndLoadFixture()
        XCTAssertTrue(app.staticTexts["Bean Street Coffee"].firstMatch.waitForExistence(timeout: 10))

        XCUIDevice.shared.press(.home)
        sleep(2)
        app.activate()

        XCTAssertTrue(app.otherElements["app-lock-root"].waitForExistence(timeout: 10), "app lock did not appear")
        XCTAssertFalse(app.staticTexts["Bean Street Coffee"].exists, "statement rows visible behind the lock")
        XCTAssertFalse(app.staticTexts["Elm Street Pharmacy"].exists, "statement rows visible behind the lock")
        #endif
    }

    /// Both actions stay reachable at the largest accessibility text size.
    @MainActor
    func testEmptyStateActionsAtLargestTextSize() throws {
        try launch(seedAccounts: true, extraArguments: [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        XCTAssertTrue(emptyState.waitForExistence(timeout: 15))
        let add = app.buttons["Add Transaction"].firstMatch
        XCTAssertTrue(add.exists)
        XCTAssertTrue(importButton.exists)
        UITestSupport.scrollToElement(importButton, in: app)
        XCTAssertTrue(importButton.isHittable, "Import a statement is off screen at AccessibilityXXXL")
        importButton.tap()
        XCTAssertTrue(app.buttons["csv-import-profile-picker"].firstMatch.waitForExistence(timeout: 10))
    }
}
