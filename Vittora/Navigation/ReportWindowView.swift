#if os(visionOS)
import SwiftUI
import VittoraCore

extension AppState {
    /// ContentView's lock rule. Every other scene (report windows, the 3D chart, the
    /// planning space) follows it: none may show figures the main window is hiding.
    /// Unlocking happens in the main window only.
    func hidesFigures(appLockEnabled: Bool) -> Bool {
        (!isUITesting || exercisesAppLockPolicy)
            && appLockEnabled
            && (isLocked || !isAuthenticated)
    }
}

/// `content` in a secondary window, or a lock notice while the main window is locked.
struct LockAwareSceneContent<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(AppState.self) private var appState
    @Environment(SettingsViewModel.self) private var settingsVM

    var body: some View {
        ZStack {
            if appState.hidesFigures(appLockEnabled: settingsVM.isAppLockEnabled) {
                ContentUnavailableView(
                    String(localized: "Vittora Is Locked"),
                    systemImage: "lock.fill",
                    description: Text(String(localized: "Unlock Vittora in its main window to see this report."))
                )
            } else {
                content()
            }

            if appState.isPrivacyShieldVisible {
                PrivacyShieldOverlay()
            }
        }
    }
}

/// A report in a window of its own, so several can sit side by side on Vision Pro.
struct ReportWindowView: View {
    static let sceneID = "report"

    let type: ReportType

    var body: some View {
        LockAwareSceneContent {
            NavigationStack {
                NavigationDestinationView(destination: .reportDetail(type: type))
                    .withNavigationDestinations()
            }
        }
    }
}

/// Opens `type` in a new window, beside the one it was opened from.
struct OpenReportWindowButton: View {
    let type: ReportType
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button {
            openWindow(id: ReportWindowView.sceneID, value: type)
        } label: {
            Label(String(localized: "Open in New Window"), systemImage: "macwindow.badge.plus")
        }
        .accessibilityIdentifier("report-open-window-\(type.rawValue)")
    }
}
#endif
