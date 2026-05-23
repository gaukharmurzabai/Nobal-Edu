import SwiftUI

/// Периодическое обновление главной и badge уведомлений, пока пользователь в приложении.
@MainActor
enum AppForegroundRefresh {
    private static var pollTask: Task<Void, Never>?

    static func start(
        auth: AuthStore,
        mainDashboard: MainDashboardStore,
        intervalSeconds: UInt64 = 60
    ) {
        stop()
        pollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: intervalSeconds * 1_000_000_000)
                guard auth.state == .authenticated,
                      auth.tokens?.accessToken != nil,
                      !AppConfig.isAPIBaseURLPlaceholder else { continue }
                await mainDashboard.refreshIfPossible(auth: auth)
                await PushNotificationService.shared.registerTokenIfNeeded(accessToken: auth.tokens?.accessToken)
            }
        }
    }

    static func stop() {
        pollTask?.cancel()
        pollTask = nil
    }
}
