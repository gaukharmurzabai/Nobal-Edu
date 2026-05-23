import SwiftUI

struct ForgotPasswordView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss

    private enum Step {
        case requestEmail
        case resetWithOTP
    }

    @State private var step: Step = .requestEmail
    @State private var email = ""
    @State private var otp = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var isSubmitting = false
    @State private var sent = false
    @State private var resetSuccess = false

    init(email: String = "", isSubmitting: Bool = false, sent: Bool = false) {
        _email = State(initialValue: email)
        _isSubmitting = State(initialValue: isSubmitting)
        _sent = State(initialValue: sent)
    }

    var body: some View {
        VStack(spacing: 0) {
            AuthNavHeader(title: "Восстановление", onBack: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(step == .requestEmail ? "Забыли пароль?" : "Новый пароль")
                        .font(.system(size: 26, weight: .semibold))
                        .padding(.top, 14)

                    Text(stepDescription)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundColor(.black.opacity(0.55))

                    if step == .requestEmail {
                        AuthField(title: "Почта", text: $email)
                    } else {
                        AuthField(title: "Код из письма", text: $otp)
                        AuthField(title: "Новый пароль", text: $newPassword, isSecure: true)
                        AuthField(title: "Повторите пароль", text: $confirmPassword, isSecure: true)
                    }

                    if let err = auth.lastErrorMessage, !err.isEmpty {
                        Text(err)
                            .font(.system(size: 13))
                            .foregroundStyle(.red.opacity(0.9))
                    }

                    Button(primaryButtonTitle) {
                        Task { await submit() }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isPrimaryDisabled)
                    .opacity(isPrimaryDisabled ? 0.6 : 1)

                    if step == .resetWithOTP {
                        Button("Отправить код повторно") {
                            Task { await resendCode() }
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DS.ColorToken.primaryBlue)
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity, alignment: .center)
                    }

                    Button("Не получается? Напишите менеджеру") {}
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(DS.ColorToken.primaryBlue)
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 2)

                    if sent, step == .requestEmail {
                        Text("Проверьте почту и введите код на следующем шаге.")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundColor(.black.opacity(0.55))
                    }

                    if resetSuccess {
                        Text("Пароль обновлён. Войдите с новым паролем.")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.green.opacity(0.9))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .background(DS.ColorToken.cardBackground)
        .navigationBarHidden(true)
    }

    private var stepDescription: String {
        switch step {
        case .requestEmail:
            return "Введите почту — мы отправим код для восстановления доступа."
        case .resetWithOTP:
            return "Введите код из письма и задайте новый пароль."
        }
    }

    private var primaryButtonTitle: String {
        if isSubmitting { return "Отправляем..." }
        if resetSuccess { return "Готово" }
        switch step {
        case .requestEmail: return sent ? "Ввести код" : "Следующий"
        case .resetWithOTP: return "Сохранить пароль"
        }
    }

    private var isPrimaryDisabled: Bool {
        if isSubmitting || resetSuccess { return true }
        switch step {
        case .requestEmail:
            return email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .resetWithOTP:
            let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
            return otp.trimmingCharacters(in: .whitespaces).isEmpty
                || !AuthPasswordPolicy.isSatisfied(newPassword)
                || newPassword != confirmPassword
                || trimmedEmail.isEmpty
        }
    }

    private func submit() async {
        guard !isSubmitting else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        switch step {
        case .requestEmail:
            if sent {
                step = .resetWithOTP
                return
            }
            let ok = await auth.forgotPassword(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
            if ok {
                sent = true
                step = .resetWithOTP
            }
        case .resetWithOTP:
            guard newPassword == confirmPassword else {
                auth.setClientError("Пароли не совпадают.")
                return
            }
            let ok = await auth.resetPassword(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                otp: otp.trimmingCharacters(in: .whitespaces),
                newPassword: newPassword
            )
            if ok {
                resetSuccess = true
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                dismiss()
            }
        }
    }

    private func resendCode() async {
        guard !isSubmitting else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        _ = await auth.forgotPassword(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

#Preview {
    NavigationStack {
        ForgotPasswordView()
            .environmentObject(AuthStore())
    }
}
