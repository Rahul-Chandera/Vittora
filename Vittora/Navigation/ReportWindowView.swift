#if os(visionOS)
import SwiftUI
import VittoraCore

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
    @Environment(AppState.self) private var appState

    var body: some View {
        LockAwareSceneContent {
            NavigationStack {
                NavigationDestinationView(destination: .reportDetail(type: type))
                    .withNavigationDestinations()
            }
        }
        // LockAwareSceneContent's own shield sits under anything the report presents.
        .windowCover { [appState] in
            appState.isPrivacyShieldVisible ? .curtain : .hidden
        } cover: {
            PrivacyShieldOverlay()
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
