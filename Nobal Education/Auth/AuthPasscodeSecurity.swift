import Foundation
import CryptoKit
import Security

enum PasscodeSecurityError: Error, LocalizedError {
    case weak
    case invalidFormat

    var errorDescription: String? {
        switch self {
        case .weak:
            return "Выберите код посложнее (не используйте 0000, 1234 и т. п.)."
        case .invalidFormat:
            return "Код‑пароль должен состоять из 4 цифр."
        }
    }
}

enum PasscodeVerificationResult: Equatable {
    case success
    case failure(message: String)
    case locked(secondsRemaining: Int)
}

/// Salted PIN hash + brute-force lockout (Keychain + UserDefaults).
enum AuthPasscodeSecurity {
    private static let hashKey = "auth.passcode.sha256"
    private static let saltKey = "auth.passcode.salt"
    private static let failedAttemptsKey = "auth.passcode.failedAttempts"
    private static let lockoutUntilKey = "auth.passcode.lockoutUntil"

    private static let maxAttempts = 5
    private static let lockoutSeconds = 30
    private static let weakCodes: Set<String> = [
        "0000", "1111", "2222", "3333", "4444", "5555", "6666", "7777", "8888", "9999",
        "1234", "4321", "1212", "1010", "2580",
    ]

    static func setPasscode(_ passcode: String) throws {
        guard passcode.count == 4, passcode.allSatisfy(\.isNumber) else {
            throw PasscodeSecurityError.invalidFormat
        }
        guard !weakCodes.contains(passcode) else {
            throw PasscodeSecurityError.weak
        }

        let salt = randomSalt()
        let hash = "v2:" + hashPasscode(passcode, salt: salt)
        try KeychainStore.set(Data(hash.utf8), key: hashKey)
        try KeychainStore.set(salt, key: saltKey)
        clearLockout()
    }

    static func verify(_ passcode: String) -> PasscodeVerificationResult {
        if let remaining = lockoutSecondsRemaining() {
            return .locked(secondsRemaining: remaining)
        }

        guard let storedData = try? KeychainStore.get(key: hashKey),
              let stored = String(data: storedData, encoding: .utf8) else {
            return .failure(message: "Код‑пароль не задан.")
        }

        let ok: Bool
        if stored.hasPrefix("v2:") {
            guard let salt = try? KeychainStore.get(key: saltKey) else {
                return .failure(message: "Не удалось проверить код‑пароль.")
            }
            ok = stored == "v2:" + hashPasscode(passcode, salt: salt)
        } else {
            ok = stored == legacySHA256(passcode)
        }

        if ok {
            clearLockout()
            return .success
        }

        registerFailedAttempt()
        if let remaining = lockoutSecondsRemaining() {
            return .locked(secondsRemaining: remaining)
        }
        return .failure(message: "Неверный код‑пароль. Попробуйте ещё раз.")
    }

    static func hasPasscode() -> Bool {
        (try? KeychainStore.get(key: hashKey)) != nil
    }

    static func clear() {
        try? KeychainStore.delete(key: hashKey)
        try? KeychainStore.delete(key: saltKey)
        clearLockout()
    }

    static func clearLockout() {
        UserDefaults.standard.removeObject(forKey: failedAttemptsKey)
        UserDefaults.standard.removeObject(forKey: lockoutUntilKey)
    }

    // MARK: - Private

    private static func hashPasscode(_ passcode: String, salt: Data) -> String {
        var data = Data()
        data.append(salt)
        data.append(Data(passcode.utf8))
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static func legacySHA256(_ passcode: String) -> String {
        let digest = SHA256.hash(data: Data(passcode.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static func randomSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes)
    }

    private static func registerFailedAttempt() {
        let attempts = UserDefaults.standard.integer(forKey: failedAttemptsKey) + 1
        UserDefaults.standard.set(attempts, forKey: failedAttemptsKey)
        if attempts >= maxAttempts {
            UserDefaults.standard.set(
                Date().timeIntervalSince1970 + Double(lockoutSeconds),
                forKey: lockoutUntilKey
            )
            UserDefaults.standard.set(0, forKey: failedAttemptsKey)
        }
    }

    private static func lockoutSecondsRemaining() -> Int? {
        let until = UserDefaults.standard.double(forKey: lockoutUntilKey)
        guard until > 0 else { return nil }
        let remaining = Int(ceil(until - Date().timeIntervalSince1970))
        guard remaining > 0 else {
            UserDefaults.standard.removeObject(forKey: lockoutUntilKey)
            return nil
        }
        return remaining
    }
}
