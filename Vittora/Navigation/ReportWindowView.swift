#if os(visionOS)
import SwiftUI
import VittoraCore

/// A report in a window of its own, so several can sit side by side on Vision Pro.
struct ReportWindowView: View {
    static let sceneID = "report"

    let type: ReportType
    @Environment(AppState.self) private var appState
    @Environment(SettingsViewModel.self) private var settingsVM

    var body: some View {
        ZStack {
            // ContentView's lock rule: a second window must not show figures the main
            // window is hiding. Unlocking happens there, and this follows appState.
            if !appState.isUITesting || appState.exercisesAppLockPolicy,
                settingsVM.isAppLockEnabled,
                appState.isLocked || !appState.isAuthenticated {
                ContentUnavailableView(
                    String(localized: "Vittora Is Locked"),
                    systemImage: "lock.fill",
                    description: Text(String(localized: "Unlock Vittora in its main window to see this report."))
                )
            } else {
                NavigationStack {
                    NavigationDestinationView(destination: .reportDetail(type: type))
                        .withNavigationDestinations()
                }
            }

            if appState.isPrivacyShieldVisible {
                PrivacyShieldOverlay()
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
