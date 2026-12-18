import Foundation
import Testing
@testable import Vittora

@Suite("Launch Promotion Tests")
struct LaunchPromotionTests {
    private func date(_ iso: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: iso))
    }

    @Test("a download before the cutoff gets Pro until the end date")
    func eligibleDownload() throws {
        let downloaded = try date("2026-12-20T09:00:00Z")
        #expect(LaunchPromotion.isActive(originalPurchaseDate: downloaded, now: try date("2027-01-10T00:00:00Z")))
        #expect(LaunchPromotion.isActive(originalPurchaseDate: downloaded, now: try date("2027-03-01T11:59:59Z")))
        #expect(!LaunchPromotion.isActive(originalPurchaseDate: downloaded, now: try date("2027-03-01T12:00:00Z")))
    }

    @Test("existing users from before the campaign qualify")
    func existingUserQualifies() throws {
        #expect(LaunchPromotion.isActive(
            originalPurchaseDate: try date("2026-08-01T00:00:00Z"),
            now: try date("2027-01-05T00:00:00Z")
        ))
    }

    @Test("30 December late evening anywhere still counts; 31 December does not")
    func cutoffBoundary() throws {
        let now = try date("2027-01-20T00:00:00Z")
        // 23:30 on 30 December in Hawaii (UTC-10).
        #expect(LaunchPromotion.isActive(originalPurchaseDate: try date("2026-12-31T09:30:00Z"), now: now))
        // Noon UTC on 31 December is 31 December everywhere.
        #expect(!LaunchPromotion.isActive(originalPurchaseDate: try date("2026-12-31T12:00:00Z"), now: now))
        #expect(!LaunchPromotion.isActive(originalPurchaseDate: try date("2027-01-10T00:00:00Z"), now: now))
    }

    @Test("no verified download date grants nothing")
    func missingDate() throws {
        #expect(!LaunchPromotion.isActive(originalPurchaseDate: nil, now: try date("2027-01-10T00:00:00Z")))
    }

    @Test("the store reads its cached date, and is off under tests")
    func storeUsesCacheAndTestSwitch() throws {
        let defaults = try #require(UserDefaults(suiteName: "LaunchPromotionTests"))
        defaults.removePersistentDomain(forName: "LaunchPromotionTests")
        defaults.set(try date("2026-12-20T09:00:00Z"), forKey: "vittora.launchPromo.originalPurchaseDate")
        let now = try date("2027-01-10T00:00:00Z")

        #expect(LaunchPromotionStore(defaults: defaults, isDisabled: false).isActive(now: now))
        #expect(!LaunchPromotionStore(defaults: defaults, isDisabled: true).isActive(now: now))
        defaults.removePersistentDomain(forName: "LaunchPromotionTests")
    }

    @Test("the promotion unlocks Pro for a free user, and changes nothing for a paid one")
    func featureGate() {
        let promo = FeatureGate(levelProvider: { .free }, ocrScansUsedThisMonth: { 99 },
                                launchPromotionActive: { true }, storeKitEnabled: true)
        #expect(promo.isProUnlocked)
        #expect(promo.canScanReceipt)

        let none = FeatureGate(levelProvider: { .free }, ocrScansUsedThisMonth: { 0 },
                               launchPromotionActive: { false }, storeKitEnabled: true)
        #expect(!none.isProUnlocked)

        let paid = FeatureGate(levelProvider: { .pro }, ocrScansUsedThisMonth: { 0 },
                               launchPromotionActive: { false }, storeKitEnabled: true)
        #expect(paid.isProUnlocked)
    }
}
