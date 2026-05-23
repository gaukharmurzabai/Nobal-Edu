import SwiftUI

/// Shared layout for the floating bottom tab bar in `MainShellView`.
enum MainShellLayout {
    static let bottomBarHeight: CGFloat = 50
    static let bottomBarVerticalPadding: CGFloat = 8
    /// Scroll content padding so CTAs are not covered by the tab bar.
    static var bottomScrollPadding: CGFloat {
        bottomBarHeight + bottomBarVerticalPadding + 24
    }
}

@MainActor
final class MainShellUIState: ObservableObject {
    @Published var selectedTab: BottomNavTab = .home
    @Published private(set) var bottomBarSuppressionCount = 0

    var showsBottomBar: Bool { bottomBarSuppressionCount == 0 }

    func suppressBottomBar() {
        bottomBarSuppressionCount += 1
    }

    func restoreBottomBar() {
        bottomBarSuppressionCount = max(0, bottomBarSuppressionCount - 1)
    }
}

private struct SuppressesMainBottomBarModifier: ViewModifier {
    @EnvironmentObject private var shellUI: MainShellUIState

    func body(content: Content) -> some View {
        content
            .onAppear { shellUI.suppressBottomBar() }
            .onDisappear { shellUI.restoreBottomBar() }
    }
}

extension View {
    /// Hides the main floating tab bar while this screen is visible (detail, chat, roadmap overlay).
    func suppressesMainBottomBar() -> some View {
        modifier(SuppressesMainBottomBarModifier())
    }

    func mainTabBottomPadding() -> some View {
        padding(.bottom, MainShellLayout.bottomScrollPadding)
    }
}
