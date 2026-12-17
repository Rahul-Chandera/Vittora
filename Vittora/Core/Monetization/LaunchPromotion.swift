import Foundation
import StoreKit
import UserNotifications

/// Winter 2026 launch campaign: anyone whose Apple Account first downloaded Vittora before
/// 31 December 2026 has Vittora Pro free until the end of 28 February 2027. Existing users qualify too.
///
/// Eligibility comes from `AppTransaction.originalPurchaseDate`, Apple's signed record of the
/// account's first download. It survives delete-and-reinstall, needs no server, and a user
/// cannot change it. Paid entitlements are untouched: this only adds a second way for
/// `FeatureGate.isProUnlocked` to answer yes.
nonisolated enum LaunchPromotion {
    /// "Before 31 December" in every time zone: midnight at UTC-12, the last place it ends.
    static let downloadCutoff = Date(timeIntervalSince1970: 1_798_718_400) // 2026-12-31T12:00:00Z
    /// Through the end of 28 February in every time zone, by the same rule.
    static let endDate = Date(timeIntervalSince1970: 1_803_902_400) // 2027-03-01T12:00:00Z

    static func isActive(originalPurchaseDate: Date?, now: Date) -> Bool {
        guard let originalPurchaseDate else { return false }
        return originalPurchaseDate < downloadCutoff && now < endDate
    }

    /// The last free day, as users read it. Built from calendar components rather than from
    /// `endDate`, which would show 1 March in time zones ahead of UTC-12.
    static var lastDayText: String {
        let components = DateComponents(calendar: .current, year: 2027, month: 2, day: 28, hour: 12)
        let day = components.date ?? endDate
        return day.formatted(.dateTime.day().month(.wide).year())
    }
}

/// Caches the account's first-download date in the monetization defaults suite, next to the
/// entitlement snapshot, so gate checks stay synchronous and work offline.
nonisolated struct LaunchPromotionStore: Sendable {
    private static let key = "vittora.launchPromo.originalPurchaseDate"
    private static let reminderID = "vittora.launchPromo.ending"

    private nonisolated(unsafe) let defaults: UserDefaults
    private let isDisabled: Bool

    /// Disabled under unit and UI tests: Xcode-signed builds get an AppTransaction dated at
    /// install, which would quietly turn every free-tier test into a Pro one.
    init(
        defaults: UserDefaults = AppUserDefaults.conversion,
        isDisabled: Bool = ProcessInfo.processInfo.arguments.contains("--uitesting")
            || ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    ) {
        self.defaults = defaults
        self.isDisabled = isDisabled
    }

    func isActive(now: Date = .now) -> Bool {
        guard !isDisabled else { return false }
        return LaunchPromotion.isActive(originalPurchaseDate: defaults.object(forKey: Self.key) as? Date, now: now)
    }

    /// Reads the signed AppTransaction once and keeps the date. An unverified or missing
    /// transaction grants nothing; a failure later never removes a date already verified.
    func refresh() async {
        guard !isDisabled, Date.now < LaunchPromotion.endDate else { return }
        if defaults.object(forKey: Self.key) == nil,
           let result = try? await AppTransaction.shared,
           case .verified(let transaction) = result {
            defaults.set(transaction.originalPurchaseDate, forKey: Self.key)
        }
        if isActive() { await scheduleEndingReminder() }
    }

    /// One reminder a week before the free period ends, only if notifications are already
    /// allowed: the campaign never prompts for permission.
    private func scheduleEndingReminder() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
        else { return }

        let fire = DateComponents(year: 2027, month: 2, day: 21, hour: 10)
        guard let fireDate = Calendar.current.date(from: fire), fireDate > .now else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your free Vittora Pro ends soon")
        content.body = String(
            localized: "Pro features stay free until \(LaunchPromotion.lastDayText). Your records stay yours either way."
        )
        let request = UNNotificationRequest(
            identifier: Self.reminderID,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: fire, repeats: false)
        )
        // Same identifier every launch, so this replaces rather than stacks.
        try? await center.add(request)
    }
}
