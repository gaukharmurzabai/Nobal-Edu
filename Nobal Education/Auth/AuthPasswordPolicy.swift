import Foundation

/// Shared password rules for register / reset flows.
enum AuthPasswordPolicy {
    static let minLength = 8

    static func isSatisfied(_ password: String) -> Bool {
        validationMessage(for: password) == nil
    }

    static func validationMessage(for password: String) -> String? {
        guard password.count >= minLength else {
            return "Пароль должен быть не короче \(minLength) символов."
        }
        let upper = password.range(of: "[A-Z]", options: .regularExpression) != nil
        let lower = password.range(of: "[a-z]", options: .regularExpression) != nil
        let digit = password.range(of: "[0-9]", options: .regularExpression) != nil
        guard upper, lower, digit else {
            return "Пароль должен содержать заглавную и строчную буквы, а также цифру."
        }
        return nil
    }
}
