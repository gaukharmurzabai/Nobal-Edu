import SwiftUI

/// PIN recovery: verify account password → set new passcode → home.
struct ForgotPasscodeView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss

    @State private var step: Step = .verifyAccount
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var isSubmitting = false
    @State private var verifyError: String?
    @State private var showForgotPassword = false

    @State private var newPasscode = ""
    @State private var confirmPasscode = ""
    @State private var isConfirmingPasscode = false
    @State private var passcodeError: String?

    private enum Step {
        case verifyAccount
        case newPasscode
    }

    var body: some View {
        Group {
            switch step {
            case .verifyAccount:
                verifyAccountStep
            case .newPasscode:
                newPasscodeStep
            }
        }
        .background(DS.ColorToken.cardBackground)
        .navigationBarHidden(true)
        .onAppear {
            if email.isEmpty, let saved = auth.lastLoginEmail {
                email = saved
            }
        }
        .navigationDestination(isPresented: $showForgotPassword) {
            ForgotPasswordView(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
                .environmentObject(auth)
        }
    }

    // MARK: - Verify

    private var verifyAccountStep: some View {
        VStack(spacing: 0) {
            AuthNavHeader(title: "Сброс кода", onBack: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Подтвердите аккаунт")
                        .font(.system(size: 26, weight: .semibold))
                        .padding(.top, 14)

                    Text("Введите почту и пароль от аккаунта Nobal Education, чтобы задать новый код‑пароль.")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundColor(DS.ColorToken.textSecondary)

                    VStack(spacing: 14) {
                        AuthField(
                            title: "Почта",
                            text: $email,
                            validation: email.isEmpty ? .none : (email.contains("@") ? .valid : .invalid)
                        )

                        AuthField(
                            title: "Пароль",
                            text: $password,
                            isSecure: !showPassword,
                            validation: password.isEmpty ? .none : .valid,
                            rightIconSystemName: showPassword ? "eye.slash" : "eye",
                            onRightIconTap: { showPassword.toggle() }
                        )
                    }

                    Button("Забыли пароль?") {
                        showForgotPassword = true
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(DS.ColorToken.primaryBlue)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                    if let verifyError {
                        Text(verifyError)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.red.opacity(0.85))
                    }

                    Button {
                        Task { await verifyAndContinue() }
                    } label: {
                        Text(isSubmitting ? "Проверяем..." : "Продолжить")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isSubmitting || !canContinueToPasscode)
                    .opacity((isSubmitting || !canContinueToPasscode) ? 0.6 : 1)
                    .padding(.top, 8)

                    Button("Выйти из аккаунта") {
                        Task {
                            await auth.logout()
                            dismiss()
                        }
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(DS.ColorToken.primaryBlue)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
    }

    private var canContinueToPasscode: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !password.isEmpty
    }

    private func verifyAndContinue() async {
        guard !isSubmitting else { return }
        isSubmitting = true
        verifyError = nil
        defer { isSubmitting = false }

        let ok = await auth.verifyAccountCredentials(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password
        )
        if ok {
            step = .newPasscode
        } else {
            verifyError = auth.lastErrorMessage
        }
    }

    // MARK: - New passcode

    private var newPasscodeStep: some View {
        VStack(spacing: 0) {
            AuthNavHeader(title: "Новый код", onBack: { step = .verifyAccount })

            VStack(alignment: .leading, spacing: 18) {
                Text(isConfirmingPasscode ? "Повторите код‑пароль" : "Новый код‑пароль")
                    .font(.system(size: 26, weight: .semibold))
                    .padding(.top, 14)

                Text("Придумайте новый 4‑значный код для входа в приложение.")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(DS.ColorToken.textSecondary)

                PasscodeDotsView(count: 4, filled: currentPasscodeValue.count)
                    .padding(.top, 8)

                if let passcodeError {
                    Text(passcodeError)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.red.opacity(0.85))
                }

                PasscodeKeypadView(
                    onDigit: { addPasscodeDigit($0) },
                    onDelete: { deletePasscodeDigit() }
                )
                .padding(.top, 6)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
        }
        .disabled(isSubmitting)
    }

    private var currentPasscodeValue: String {
        isConfirmingPasscode ? confirmPasscode : newPasscode
    }

    private func addPasscodeDigit(_ digit: Int) {
        guard (0...9).contains(digit) else { return }
        passcodeError = nil

        if isConfirmingPasscode {
            guard confirmPasscode.count < 4 else { return }
            confirmPasscode.append(String(digit))
            if confirmPasscode.count == 4 {
                if confirmPasscode == newPasscode {
                    Task { await submitNewPasscode() }
                } else {
                    passcodeError = "Коды не совпадают. Попробуйте снова."
                    newPasscode = ""
                    confirmPasscode = ""
                    isConfirmingPasscode = false
                }
            }
        } else {
            guard newPasscode.count < 4 else { return }
            newPasscode.append(String(digit))
            if newPasscode.count == 4 {
                isConfirmingPasscode = true
            }
        }
    }

    private func deletePasscodeDigit() {
        passcodeError = nil
        if isConfirmingPasscode {
            if !confirmPasscode.isEmpty { confirmPasscode.removeLast() }
        } else if !newPasscode.isEmpty {
            newPasscode.removeLast()
        }
    }

    private func submitNewPasscode() async {
        guard !isSubmitting else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        let ok = await auth.resetPasscodeAfterCredentialCheck(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password,
            newPasscode: newPasscode
        )
        if !ok {
            passcodeError = auth.lastErrorMessage
            newPasscode = ""
            confirmPasscode = ""
            isConfirmingPasscode = false
        }
    }
}

#Preview {
    NavigationStack {
        ForgotPasscodeView()
            .environmentObject(AuthStore())
    }
}
