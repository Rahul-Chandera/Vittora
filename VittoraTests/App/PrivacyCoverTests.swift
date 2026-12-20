#if os(iOS)
import SwiftUI
import Testing
import UIKit
import VittoraCore
@testable import Vittora

/// The privacy shield and the lock screen have to sit above whatever is presented, not
/// only above the root view. Both were once drawn inside ContentView's ZStack, which
/// left every sheet's figures readable in the app switcher.
@Suite("Privacy Cover Tests", .serialized)
@MainActor
struct PrivacyCoverTests {

    /// Catches the shield going back inside the root view, under the sheet.
    @Test("privacy shield covers a presented sheet and gives it back afterwards",
          arguments: [UIModalPresentationStyle.pageSheet, .fullScreen])
    func shieldCoversPresentedSheet(_ style: UIModalPresentationStyle) async throws {
        let host = try await Host(appLockEnabled: false, presenting: style)
        defer { host.tearDown() }
        #expect(host.isSheetOnTop)

        host.appState.isPrivacyShieldVisible = true
        #expect(await host.becomesTrue { !host.isSheetOnTop }, "The sheet is still exposed under the shield")

        host.appState.isPrivacyShieldVisible = false
        #expect(await host.becomesTrue { host.isSheetOnTop }, "The shield must lift when the app is active")
    }

    /// Catches a sheet staying readable over the lock screen after returning to the app.
    @Test("lock screen covers a presented sheet, with no gap when the shield lifts",
          arguments: [UIModalPresentationStyle.pageSheet, .fullScreen])
    func lockCoversPresentedSheet(_ style: UIModalPresentationStyle) async throws {
        let host = try await Host(appLockEnabled: true, presenting: style)
        defer { host.tearDown() }
        #expect(host.isSheetOnTop)

        host.appState.isPrivacyShieldVisible = true
        #expect(await host.becomesTrue { !host.isSheetOnTop })

        // What VittoraApp does on becoming active past the lock timeout.
        host.appState.isLocked = true
        host.appState.isAuthenticated = false
        host.appState.isPrivacyShieldVisible = false

        let wasExposed = await host.becomesTrue(within: .seconds(1)) { host.isSheetOnTop }
        #expect(!wasExposed, "The sheet showed through between the shield and the lock screen")
        #expect(host.coverWindow?.isKeyWindow == true, "Keyboard input must go to the lock screen")

        host.appState.isAuthenticated = true
        host.appState.isLocked = false
        #expect(await host.becomesTrue { host.isSheetOnTop }, "Unlocking must give the screen back")
        #expect(host.window.isKeyWindow)
    }

    /// ContentView in a real window of the test host's scene, with a presentation on top
    /// of it. A full-screen one also takes ContentView itself off screen.
    @MainActor
    private final class Host {
        let appState = AppState(isAuthenticated: true)
        let window: UIWindow
        private let sheet = UIViewController()
        private let previousKeyWindow: UIWindow?
        /// The test host app's own windows, which may include a cover of its own.
        private let unrelatedWindows: Set<UIWindow>

        init(appLockEnabled: Bool, presenting style: UIModalPresentationStyle) async throws {
            let scene = try #require(
                UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            )
            previousKeyWindow = scene.keyWindow
            unrelatedWindows = Set(scene.windows)
            let settings = SettingsViewModel(keychainService: MockKeychainService())
            await settings.updateAppLockEnabled(appLockEnabled)

            window = UIWindow(windowScene: scene)
            window.windowLevel = .normal + 1
            window.rootViewController = UIHostingController(
                rootView: ContentView()
                    .environment(appState)
                    .environment(settings)
                    .environment(SyncStatusService(isMonitoringEnabled: false))
            )
            window.makeKeyAndVisible()

            sheet.view.backgroundColor = .red
            sheet.modalPresentationStyle = style
            window.rootViewController?.present(sheet, animated: false)
            try #require(await becomesTrue { self.isSheetOnTop })
        }

        /// The top window that appeared above the one under test.
        var coverWindow: UIWindow? {
            window.windowScene?.windows
                .filter { !$0.isHidden && $0.windowLevel > window.windowLevel && !unrelatedWindows.contains($0) }
                .max { $0.windowLevel < $1.windowLevel }
        }

        /// Whether a touch in the middle of the screen would land on the sheet.
        var isSheetOnTop: Bool {
            let center = CGPoint(x: window.bounds.midX, y: window.bounds.midY)
            let hit = coverWindow?.hitTest(center, with: nil) ?? window.hitTest(center, with: nil)
            return hit?.isDescendant(of: sheet.view) == true
        }

        func becomesTrue(
            within limit: Duration = .seconds(5),
            _ condition: () -> Bool
        ) async -> Bool {
            let deadline = ContinuousClock.now + limit
            while ContinuousClock.now < deadline {
                if condition() { return true }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return condition()
        }

        func tearDown() {
            window.rootViewController?.dismiss(animated: false)
            window.isHidden = true
            window.rootViewController = nil
            previousKeyWindow?.makeKey()
        }
    }
}
#endif
