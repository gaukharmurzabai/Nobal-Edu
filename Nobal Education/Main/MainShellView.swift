import SwiftUI

struct MainShellView: View {
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @EnvironmentObject private var shellUI: MainShellUIState

    private var tab: Binding<BottomNavTab> {
        Binding(
            get: { shellUI.selectedTab },
            set: { shellUI.selectedTab = $0 }
        )
    }

    var body: some View {
        Group {
            switch shellUI.selectedTab {
            case .home:
                HomeView()
            case .calendar:
                CalendarDashboardView()
            case .navigator:
                NavigatorPathView()
            case .profile:
                ProfileTabView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if shellUI.showsBottomBar {
                BottomNavView(selection: tab, chromeBackground: DS.ColorToken.surface)
                    .padding(.horizontal, 20)
                    .padding(.vertical, MainShellLayout.bottomBarVerticalPadding / 2)
                    .shadow(color: Color.black.opacity(0.12), radius: 20, x: 0, y: 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: shellUI.showsBottomBar)
        .background(DS.ColorToken.groupedCanvas.ignoresSafeArea())
    }
}

#Preview("Main shell") {
    MainShellView()
        .environmentObject(AuthStore())
        .environmentObject(MainDashboardStore())
        .environmentObject(ConsultantStore())
        .environmentObject(MainShellUIState())
}
