import SwiftData
import SwiftUI

struct MainAppView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var mainDashboard = MainDashboardStore()
    @StateObject private var consultantStore = ConsultantStore()
    @StateObject private var shellUI = MainShellUIState()

    var body: some View {
        MainShellView()
            .environmentObject(auth)
            .environmentObject(mainDashboard)
            .environmentObject(consultantStore)
            .environmentObject(shellUI)
            .onAppear {
                mainDashboard.attachOfflinePersistence(modelContext)
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active:
                    AppForegroundRefresh.start(auth: auth, mainDashboard: mainDashboard)
                    Task {
                        await mainDashboard.refreshIfPossible(auth: auth)
                        await PushNotificationService.shared.registerTokenIfNeeded(
                            accessToken: auth.tokens?.accessToken
                        )
                    }
                case .background, .inactive:
                    AppForegroundRefresh.stop()
                @unknown default:
                    break
                }
            }
            .task(id: auth.state) {
                guard auth.state == .authenticated else {
                    AppForegroundRefresh.stop()
                    return
                }
                async let dashboard: Void = mainDashboard.refreshIfPossible(auth: auth)
                async let consultant: Void = consultantStore.load(auth: auth)
                async let push: Void = PushNotificationService.shared.registerTokenIfNeeded(
                    accessToken: auth.tokens?.accessToken
                )
                _ = await (dashboard, consultant, push)
                if scenePhase == .active {
                    AppForegroundRefresh.start(auth: auth, mainDashboard: mainDashboard)
                }
            }
            .onDisappear {
                AppForegroundRefresh.stop()
            }
    }
}
