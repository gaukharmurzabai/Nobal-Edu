import Foundation
import LocalAuthentication
import SwiftUI

@MainActor
final class AuthStore: ObservableObject {
    enum State: Equatable {
        case loading
        case unauthenticated
        case onboarding
        case needsAccessProtection
        /// After PIN unlock — logo splash, then home.
        case postUnlockSplash
        case authenticated
    }

    struct PendingRegistration: Equatable {
        let email: String
        let password: String
    }

    @Published private(set) var state: State = .loading
    @Published private(set) var lastErrorMessage: String?

    func setClientError(_ message: String?) {
        lastErrorMessage = message
    }

    private let api: AuthAPI
    private let profileAPI: ProfileAPI
    private(set) var tokens: AuthTokens?
    private(set) var currentUserId: String?
    private(set) var pendingRegistration: PendingRegistration?

    private static let tokensKey = "auth.tokens"
    private static let userIdKey = "auth.userId"
    private static let lastLoginEmailKey = "auth.lastLoginEmail"
    private static let onboardingCompletedKey = "auth.onboarding.completed"
    private static let accessProtectionKey = "auth.accessProtection.enabled"

    var lastLoginEmail: String? {
        UserDefaults.standard.string(forKey: Self.lastLoginEmailKey)
    }

    init(api: AuthAPI = AuthAPI(), profileAPI: ProfileAPI = ProfileAPI()) {
        self.api = api
        self.profileAPI = profileAPI

        let tokenData: Data?
        do {
            tokenData = try KeychainStore.get(key: Self.tokensKey)
        } catch {
            tokenData = nil
        }

        guard let data = tokenData, !data.isEmpty else {
            Task { await APISession.shared.setAccessToken(nil) }
            tokens = nil
            currentUserId = nil
            pendingRegistration = nil
            state = .unauthenticated
            return
        }

        Task { await restoreSessionFromKeychain(data) }
        startSessionRestoreWatchdog()
    }

    /// Prevents an indefinite splash if keychain restore or backend sync hangs.
    private func startSessionRestoreWatchdog() {
        Task {
            try? await Task.sleep(for: .seconds(15))
            guard state == .loading else { return }
            lastErrorMessage = "Не удалось восстановить сессию. Войдите снова."
            await invalidateSession()
        }
    }

    var hasPendingRegistration: Bool {
        pendingRegistration != nil
    }

    private func restoreSessionFromKeychain(_ keychainData: Data) async {
        let started = ContinuousClock.now
        let minimumSplash: Duration = .milliseconds(350)

        do {
            self.tokens = try AuthJSON.decodeTokens(keychainData)
            await APISession.shared.setAccessToken(self.tokens?.accessToken)
            self.currentUserId = UserDefaults.standard.string(forKey: Self.userIdKey)
            pendingRegistration = nil
            await syncOnboardingFromBackendIfNeeded()
            applyPostAuthState()
        } catch {
            await invalidateSession()
        }

        let elapsed = started.duration(to: ContinuousClock.now)
        if self.tokens != nil, elapsed < minimumSplash {
            try? await Task.sleep(for: minimumSplash - elapsed)
        }
    }

    var isAccessProtectionEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: Self.accessProtectionKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.accessProtectionKey) }
    }

    func setAccessProtection(enabled: Bool) {
        isAccessProtectionEnabled = enabled
        if enabled, tokens != nil {
            state = .needsAccessProtection
        }
    }

    func markAccessProtectionCompleted() {
        guard tokens != nil else {
            state = .unauthenticated
            return
        }
        state = .postUnlockSplash
    }

    func completePostUnlockSplash() {
        guard tokens != nil else {
            state = .unauthenticated
            return
        }
        if !UserDefaults.standard.bool(forKey: Self.onboardingCompletedKey) {
            UserDefaults.standard.set(true, forKey: Self.onboardingCompletedKey)
        }
        state = .authenticated
    }

    var hasPasscode: Bool {
        AuthPasscodeSecurity.hasPasscode()
    }

    func setPasscode(_ passcode: String) throws {
        try AuthPasscodeSecurity.setPasscode(passcode)
    }

    func verifyPasscode(_ passcode: String) -> PasscodeVerificationResult {
        AuthPasscodeSecurity.verify(passcode)
    }

    func clearPasscode() {
        AuthPasscodeSecurity.clear()
    }

    /// Checks email/password without changing app state (forgot-PIN step 1).
    func verifyAccountCredentials(email: String, password: String) async -> Bool {
        lastErrorMessage = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty else {
            lastErrorMessage = "Введите почту."
            return false
        }
        do {
            _ = try await api.login(email: trimmedEmail, password: password)
            saveLastLoginEmail(trimmedEmail)
            return true
        } catch {
            lastErrorMessage = authErrorMessage(for: error)
            return false
        }
    }

    /// Forgot PIN: verify email/password, replace local passcode, then splash → home.
    func resetPasscodeAfterCredentialCheck(
        email: String,
        password: String,
        newPasscode: String
    ) async -> Bool {
        lastErrorMessage = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty else {
            lastErrorMessage = "Введите почту."
            return false
        }
        do {
            let session = try await api.login(email: trimmedEmail, password: password)
            try await persistSession(session)
            saveLastLoginEmail(trimmedEmail)
            await syncOnboardingFromBackendIfNeeded()
            clearPasscode()
            try setPasscode(newPasscode)
            state = .postUnlockSplash
            return true
        } catch let error as PasscodeSecurityError {
            lastErrorMessage = error.localizedDescription
            return false
        } catch {
            lastErrorMessage = authErrorMessage(for: error)
            return false
        }
    }

    func unlockWithBiometrics() async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Отмена"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }
        do {
            return try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Это позволит входить в Nobal Education с помощью Face ID."
            )
        } catch {
            return false
        }
    }

    /// Step 1/4 — email/password сақталады; backend-ке тіркелу 4-қадамда (`completeRegistration`).
    func storeRegistrationCredentials(email: String, password: String) -> Bool {
        lastErrorMessage = nil
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty else {
            lastErrorMessage = "Введите почту."
            return false
        }
        if let policyError = AuthPasswordPolicy.validationMessage(for: password) {
            lastErrorMessage = policyError
            return false
        }
        pendingRegistration = PendingRegistration(email: trimmedEmail, password: password)
        saveLastLoginEmail(trimmedEmail)
        state = .onboarding
        return true
    }

    /// Step 4/4 — тіркелу + профиль (нақты аты, без placeholder «Student»).
    func completeRegistration(
        firstName: String,
        lastName: String,
        gpa: Double?,
        satScore: Int?,
        ieltsScore: Double?
    ) async -> Bool {
        guard let pending = pendingRegistration else {
            lastErrorMessage = "Данные регистрации не найдены. Начните с шага почты и пароля."
            return false
        }
        lastErrorMessage = nil

        let given = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        let family = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
        let fullName = [given, family].filter { !$0.isEmpty }.joined(separator: " ")
        guard !fullName.isEmpty else {
            lastErrorMessage = "Укажите имя и фамилию."
            return false
        }

        do {
            let session = try await api.register(
                email: pending.email,
                fullName: fullName,
                groupType: "D",
                courseYear: 2,
                password: pending.password
            )
            pendingRegistration = nil
            saveLastLoginEmail(pending.email)
            try await persistSession(session)
            await syncOnboardingFromBackendIfNeeded()

            try await updateOnboardingProfile(
                accessToken: session.tokens.accessToken,
                userId: session.userId,
                fullName: fullName,
                gpa: gpa,
                satScore: satScore,
                ieltsScore: ieltsScore
            )
            return true
        } catch {
            lastErrorMessage = authErrorMessage(for: error)
            return false
        }
    }

    func login(email: String, password: String) async -> Bool {
        lastErrorMessage = nil
        pendingRegistration = nil
        do {
            let session = try await api.login(email: email, password: password)
            try await persistSession(session)
            saveLastLoginEmail(email)
            await syncOnboardingFromBackendIfNeeded()
            applyPostAuthState()
            return true
        } catch {
            lastErrorMessage = authErrorMessage(for: error)
            return false
        }
    }

    func refreshIfPossible() async -> Bool {
        guard let refreshToken = tokens?.refreshToken else {
            await invalidateSession()
            return false
        }
        do {
            let refreshed = try await api.refresh(refreshToken: refreshToken)
            try await persistTokens(refreshed.tokens)
            AuthSessionMetadata.save(sessionId: refreshed.sessionId)
            return true
        } catch {
            await invalidateSession()
            return false
        }
    }

    func logout() async {
        let access = tokens?.accessToken
        let refresh = tokens?.refreshToken
        await invalidateSession()
        if let access, let refresh {
            Task.detached {
                try? await AuthAPI().logout(accessToken: access, refreshToken: refresh)
            }
        }
    }

    func forgotPassword(email: String) async -> Bool {
        do {
            _ = try await api.forgotPassword(email: email)
            return true
        } catch {
            lastErrorMessage = authErrorMessage(for: error)
            return false
        }
    }

    func resetPassword(email: String, otp: String, newPassword: String) async -> Bool {
        if let policyError = AuthPasswordPolicy.validationMessage(for: newPassword) {
            lastErrorMessage = policyError
            return false
        }
        do {
            _ = try await api.resetPassword(email: email, otp: otp, newPassword: newPassword)
            return true
        } catch {
            lastErrorMessage = authErrorMessage(for: error)
            return false
        }
    }

    func changePassword(old: String, new: String) async -> Bool {
        guard let accessToken = tokens?.accessToken else { return false }
        if let policyError = AuthPasswordPolicy.validationMessage(for: new) {
            lastErrorMessage = policyError
            return false
        }
        guard old != new else {
            lastErrorMessage = "Новый пароль должен отличаться от текущего."
            return false
        }
        do {
            _ = try await api.changePassword(accessToken: accessToken, oldPassword: old, newPassword: new)
            return true
        } catch {
            lastErrorMessage = authErrorMessage(for: error)
            return false
        }
    }

    /// Profile update for users who already have a session (e.g. resumed onboarding).
    func saveOnboardingProfile(
        firstName: String,
        lastName: String,
        gpa: Double?,
        satScore: Int?,
        ieltsScore: Double?
    ) async -> Bool {
        guard let accessToken = tokens?.accessToken, let userId = currentUserId else {
            lastErrorMessage = "Сессия не найдена. Войдите снова."
            return false
        }
        lastErrorMessage = nil

        let given = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
        let family = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
        let fullName = [given, family].filter { !$0.isEmpty }.joined(separator: " ")

        do {
            try await updateOnboardingProfile(
                accessToken: accessToken,
                userId: userId,
                fullName: fullName,
                gpa: gpa,
                satScore: satScore,
                ieltsScore: ieltsScore
            )
            return true
        } catch {
            lastErrorMessage = authErrorMessage(for: error)
            return false
        }
    }

    func finishOnboarding() {
        guard tokens != nil else {
            state = .unauthenticated
            return
        }
        UserDefaults.standard.set(true, forKey: Self.onboardingCompletedKey)
        if isAccessProtectionEnabled, hasPasscode {
            state = .needsAccessProtection
        } else {
            state = .authenticated
        }
    }

    private func applyPostAuthState() {
        guard tokens != nil else {
            state = .unauthenticated
            return
        }

        let onboardingDone = UserDefaults.standard.bool(forKey: Self.onboardingCompletedKey)

        if !onboardingDone {
            if pendingRegistration != nil {
                state = .onboarding
                return
            }
            // Account on device + PIN — returning user (not «about you» resume).
            if hasPasscode {
                state = isAccessProtectionEnabled ? .needsAccessProtection : .postUnlockSplash
                return
            }
            state = .onboarding
            return
        }

        if isAccessProtectionEnabled, hasPasscode {
            state = .needsAccessProtection
        } else {
            state = .authenticated
        }
    }

    private func persistSession(_ session: AuthSession) async throws {
        try await persistTokens(session.tokens)
        currentUserId = session.userId
        UserDefaults.standard.set(session.userId, forKey: Self.userIdKey)
        AuthSessionMetadata.save(sessionId: session.sessionId)
    }

    private func persistTokens(_ tokens: AuthTokens) async throws {
        self.tokens = tokens
        await APISession.shared.setAccessToken(tokens.accessToken)
        let data = try AuthJSON.encodeTokens(tokens)
        try KeychainStore.set(data, key: Self.tokensKey)
    }

    private func updateOnboardingProfile(
        accessToken: String,
        userId: String,
        fullName: String,
        gpa: Double?,
        satScore: Int?,
        ieltsScore: Double?
    ) async throws {
        async let profileTask: Void = profileAPI.updateStudentProfile(
            accessToken: accessToken,
            studentId: userId,
            body: ProfileUpdateRequest(
                groupType: nil,
                courseYear: nil,
                gpa: gpa,
                ieltsPassed: ieltsScore.map { $0 > 0 },
                ieltsScore: ieltsScore,
                satPassed: satScore.map { $0 > 0 },
                satScore: satScore,
                targetCountry: nil,
                targetMajor: nil,
                notes: nil
            )
        )
        if !fullName.isEmpty {
            async let nameTask: Void = profileAPI.updateUserMe(accessToken: accessToken, fullName: fullName)
            _ = try await (profileTask, nameTask)
        } else {
            try await profileTask
        }
    }

    private func saveLastLoginEmail(_ email: String) {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        UserDefaults.standard.set(trimmed, forKey: Self.lastLoginEmailKey)
    }

    private func invalidateSession() async {
        try? KeychainStore.delete(key: Self.tokensKey)
        UserDefaults.standard.removeObject(forKey: Self.userIdKey)
        AuthSessionMetadata.clear()
        clearPasscode()
        tokens = nil
        currentUserId = nil
        pendingRegistration = nil
        await APISession.shared.setAccessToken(nil)
        state = .unauthenticated
    }

    private func syncOnboardingFromBackendIfNeeded() async {
        guard !UserDefaults.standard.bool(forKey: Self.onboardingCompletedKey),
              let token = tokens?.accessToken else { return }
        guard let profile = try? await MainDashboardAPI().fetchCurrentUser(accessToken: token) else { return }
        if Self.isProfileComplete(fullName: profile.fullName) {
            UserDefaults.standard.set(true, forKey: Self.onboardingCompletedKey)
        }
    }

    private static func isProfileComplete(fullName: String) -> Bool {
        let trimmed = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return trimmed.lowercased() != "student"
    }

    private func authErrorMessage(for error: Error) -> String {
        if AppConfig.isAPIBaseURLPlaceholder {
            return "API_BASE_URL не настроен. Укажите реальный URL сервера в Info.plist (ключ API_BASE_URL)."
        }
        if case APIError.server(let code, _, _) = error {
            if code == 502 {
                let host = AppConfig.apiBaseURL.host?.lowercased() ?? ""
                if host.contains("trycloudflare.com") || host.contains("ngrok") {
                    return "Сервер недоступен (502). Запустите Docker/API, затем cloudflared/ngrok и вставьте новый URL в Info.plist → API_BASE_URL."
                }
                return "Сервер временно недоступен (502). Попробуйте позже."
            }
            if code == 405 {
                return "Сервер вернул 405. Проверьте метод HTTP и путь на сервере."
            }
        }
        if let ns = error as NSError?, ns.domain == "KeychainStore" {
            return "Не удалось сохранить сессию в Keychain (код \(ns.code))."
        }
        return (error as? LocalizedError)?.errorDescription ?? "Ошибка."
    }
}
