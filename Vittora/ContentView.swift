import SwiftUI
import VittoraCore

struct ContentView: View {
    @Environment(AppState.self) private var appState
    @Environment(SettingsViewModel.self) private var settingsVM
    @Environment(\.dependencies) private var dependencies

    var body: some View {
        ZStack {
            if isLockedOut {
                #if os(macOS)
                AppLockView()
                #else
                // The lock screen is in the window cover below. The content still goes:
                // nothing with figures on it stays mounted behind a lock.
                VColors.background.ignoresSafeArea()
                #endif
            } else {
                // On the unlocked content only: on the ZStack it overwrote the lock
                // screen's own "app-lock-root".
                Group {
                    if !appState.isOnboardingComplete {
                        OnboardingView(
                            createAccountUseCase: CreateAccountUseCase(
                                accountRepository: dependencies.accountRepository
                            )
                        )
                    } else {
                        #if os(macOS)
                        SidebarNavigation()
                        #else
                        AppTabView()
                        #endif
                    }
                }
                .accessibilityIdentifier("content-root")
            }

            #if os(macOS)
            if appState.isPrivacyShieldVisible {
                PrivacyShieldOverlay()
                    .transition(.opacity)
                    .zIndex(1)
            }
            #endif
        }
        .errorAlert(message: Binding(
            get: { appState.watchBridgeErrorMessage },
            set: { appState.watchBridgeErrorMessage = $0 }
        ))
        #if os(iOS) || os(visionOS)
        .windowCover { [appState, settingsVM] in
            if appState.hidesFigures(appLockEnabled: settingsVM.isAppLockEnabled) { return .interactive }
            return appState.isPrivacyShieldVisible ? .curtain : .hidden
        } cover: {
            LockAndPrivacyCover()
        }
        .onAppear {
            KeyboardDismissGesture.installIfNeeded()
        }
        #endif
        .onAppear {
            mirrorAppLockSession()
        }
        .onChange(of: settingsVM.isAppLockEnabled) { _, _ in
            mirrorAppLockSession()
        }
        .onChange(of: settingsVM.appLockTimeout) { _, _ in
            mirrorAppLockSession()
        }
        .onChange(of: appState.isLocked) { _, _ in
            mirrorAppLockSession()
        }
        .onChange(of: appState.isAuthenticated) { _, _ in
            mirrorAppLockSession()
        }
        .onChange(of: appState.isOnboardingComplete) { _, isComplete in
            // Onboarding writes the name/currency straight to storage; refresh the
            // shared view model so the main app shows them without a restart.
            if isComplete {
                settingsVM.reloadPersistedProfile()
            }
        }
    }

    private var isLockedOut: Bool {
        appState.hidesFigures(appLockEnabled: settingsVM.isAppLockEnabled)
    }

    private func mirrorAppLockSession() {
        AppLockSessionMirror.mirrorFromAppState(
            isAppLockEnabled: settingsVM.isAppLockEnabled,
            isLocked: appState.isLocked,
            isAuthenticated: appState.isAuthenticated,
            timeout: settingsVM.appLockTimeout.timeInterval
        )
    }
}

#if os(iOS) || os(visionOS)
/// What covers the app's window: the lock screen, the privacy shield, or the shield over
/// the lock screen while Face ID is asking.
private struct LockAndPrivacyCover: View {
    @Environment(AppState.self) private var appState
    @Environment(SettingsViewModel.self) private var settingsVM

    var body: some View {
        ZStack {
            if appState.hidesFigures(appLockEnabled: settingsVM.isAppLockEnabled) {
                AppLockView()
            }
            if appState.isPrivacyShieldVisible {
                PrivacyShieldOverlay()
            }
        }
    }
}
#endif

struct PrivacyShieldOverlay: View {
    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: VSpacing.md) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(VColors.primaryOnSurface)
                    .accessibilityHidden(true)

                Text(String(localized: "Private data hidden"))
                    .font(VTypography.bodyBold)
                    .foregroundStyle(VColors.textPrimary)
            }
        }
        // Deliberately NOT .privacySensitive(): this overlay IS the privacy
        // cover. Marking it sensitive made the system redact its own icon and
        // label into a box + bar during Face ID auth (scene inactive).
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "Private financial data is hidden"))
    }
}

#Preview {
    ContentView()
        .environment(AppState())
        .environment(SettingsViewModel())
        .environment(SyncStatusService())
}
