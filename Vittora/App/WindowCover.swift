#if os(iOS) || os(visionOS)
import SwiftUI
import UIKit

enum WindowCoverMode {
    case hidden
    /// Covers the screen and nothing more.
    case curtain
    /// A screen to use, such as the lock screen. It takes hardware-keyboard input, which
    /// would otherwise still go to whatever is underneath.
    case interactive
}

extension View {
    /// Shows `cover` in a window of its own, above everything this scene presents.
    ///
    /// Sheets, full-screen covers and alerts are presented above the view that declares
    /// them, so an overlay inside the root view leaves them, and the figures on them, in
    /// plain sight. A window covers all of them without touching a presentation site.
    ///
    /// - Parameter mode: Read outside `body`, so it must capture observable objects, not
    ///   a view's `@Environment` or `@State`.
    func windowCover(
        mode: @escaping @MainActor @Sendable () -> WindowCoverMode,
        @ViewBuilder cover: () -> some View
    ) -> some View {
        background(WindowCoverAnchor(mode: mode, cover: cover()).accessibilityHidden(true))
    }
}

/// An empty view that tells the controller which scene to cover.
private struct WindowCoverAnchor<Cover: View>: UIViewRepresentable {
    let mode: @MainActor @Sendable () -> WindowCoverMode
    let cover: Cover

    func makeCoordinator() -> WindowCoverController {
        WindowCoverController(mode: mode)
    }

    func makeUIView(context: Context) -> WindowCoverAnchorView {
        let view = WindowCoverAnchorView()
        view.isUserInteractionEnabled = false
        view.controller = context.coordinator
        return view
    }

    func updateUIView(_ view: WindowCoverAnchorView, context: Context) {
        // A separate window is a separate SwiftUI tree: hand it this one's environment.
        context.coordinator.cover = AnyView(cover.environment(\.self, context.environment))
    }

    static func dismantleUIView(_ view: WindowCoverAnchorView, coordinator: WindowCoverController) {
        coordinator.stop()
    }
}

private final class WindowCoverAnchorView: UIView {
    weak var controller: WindowCoverController?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        // nil while a full-screen presentation has taken this view off screen, which is
        // exactly when the cover is needed: the controller keeps the window it knows.
        if let window { controller?.coveredWindow = window }
    }
}

/// Observes `mode` itself instead of waiting for a view update: SwiftUI stops updating
/// views that a full-screen presentation has taken off screen.
@MainActor
private final class WindowCoverController {
    var cover = AnyView(EmptyView()) {
        didSet { (coverWindow?.rootViewController as? UIHostingController<AnyView>)?.rootView = cover }
    }
    weak var coveredWindow: UIWindow? {
        didSet { apply() }
    }

    private var mode = WindowCoverMode.hidden
    private var coverWindow: UIWindow?
    private var observation: Task<Void, Never>?

    init(mode: @escaping @MainActor @Sendable () -> WindowCoverMode) {
        observation = Task { [weak self] in
            for await newMode in Observations(mode) {
                self?.mode = newMode
                self?.apply()
            }
        }
    }

    func stop() {
        observation?.cancel()
        mode = .hidden
        apply()
    }

    private func apply() {
        guard mode != .hidden else {
            removeCover()
            return
        }
        guard let scene = coveredWindow?.windowScene else { return }

        let window = coverWindow ?? makeCoverWindow(in: scene)
        coverWindow = window
        window.isHidden = false
        if mode == .interactive, !window.isKeyWindow {
            window.makeKey()
        }
    }

    private func makeCoverWindow(in scene: UIWindowScene) -> UIWindow {
        let host = UIHostingController(rootView: cover)
        host.view.backgroundColor = .clear
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .alert + 1
        window.rootViewController = host
        window.accessibilityViewIsModal = true
        return window
    }

    private func removeCover() {
        guard let window = coverWindow else { return }
        let wasKey = window.isKeyWindow
        coverWindow = nil
        window.isHidden = true
        window.rootViewController = nil
        if wasKey { coveredWindow?.makeKey() }
    }
}
#endif
