import Foundation
import UIKit
import UserNotifications

/// APNs тіркеу + синхронизация с `POST /api/v1/devices/register`.
@MainActor
final class PushNotificationService: NSObject, ObservableObject {
    static let shared = PushNotificationService()

    @Published private(set) var deviceTokenHex: String?
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private static let tokenKey = "push.deviceToken.hex"
    private static let lastRegisteredKey = "push.deviceToken.lastRegistered"

    private let devicesAPI = DevicesAPI()

    private override init() {
        super.init()
        deviceTokenHex = UserDefaults.standard.string(forKey: Self.tokenKey)
    }

    func configureOnLaunch() {
        UNUserNotificationCenter.current().delegate = self
        Task { await refreshAuthorizationStatus() }
    }

    func requestAuthorizationAndRegister() async {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            guard granted else { return }
            await MainActor.run {
                UIApplication.shared.registerForRemoteNotifications()
            }
        } catch {
            await refreshAuthorizationStatus()
        }
    }

    func didRegister(deviceToken: Data) {
        let hex = deviceToken.map { String(format: "%02x", $0) }.joined()
        deviceTokenHex = hex
        UserDefaults.standard.set(hex, forKey: Self.tokenKey)
        Task { await registerTokenIfNeeded(accessToken: nil) }
    }

    func didFailToRegister(error: Error) {
        #if DEBUG
        print("[Push] register failed: \(error.localizedDescription)")
        #endif
    }

    func registerTokenIfNeeded(accessToken: String?) async {
        guard let hex = deviceTokenHex, !hex.isEmpty else { return }
        guard let accessToken, !AppConfig.isAPIBaseURLPlaceholder else { return }
        if UserDefaults.standard.string(forKey: Self.lastRegisteredKey) == hex { return }

        do {
            try await devicesAPI.register(accessToken: accessToken, tokenHex: hex)
            UserDefaults.standard.set(hex, forKey: Self.lastRegisteredKey)
        } catch {
            #if DEBUG
            print("[Push] backend register failed: \(error.localizedDescription)")
            #endif
        }
    }

    private func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }
}

extension PushNotificationService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        // Deeplink routing — NotificationsView / MainShellUIState
    }
}
