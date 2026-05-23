import SwiftUI

struct RegisterCredentialsStepView: View {
    @EnvironmentObject private var auth: AuthStore

    let step: Int
    let totalSteps: Int
    let onBack: () -> Void
    let onSuccess: () -> Void

    @State private var email = ""
    @State private var password = ""
    @State private var agreed = false
    @State private var isSubmitting = false
    @State private var showPassword = false

    var body: some View {
        VStack(spacing: 0) {
            ProgressHeader(step: step, totalSteps: totalSteps, onBack: onBack)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Начните работу со своим аккаунтом!")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                        .padding(.top, 20)

                    VStack(spacing: 18) {
                        AuthField(
                            title: "Почта",
                            text: $email,
                            validation: emailValidation
                        )

                        AuthField(
                            title: "Пароль",
                            text: $password,
                            isSecure: !showPassword,
                            validation: passwordValidation,
                            rightIconSystemName: showPassword ? "eye.slash" : "eye",
                            onRightIconTap: { showPassword.toggle() }
                        )
                    }
                    .padding(.top, 28)

                    Spacer(minLength: 80)

                    TermsAgreementView(agreed: $agreed)
                        .padding(.bottom, 16)

                    Button {
                        Task { await submit() }
                    } label: {
                        Group {
                            if isSubmitting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Начать")
                            }
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isSubmitting || !agreed || !isFormValid)
                    .opacity((isSubmitting || !agreed || !isFormValid) ? 0.6 : 1)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .background(DS.ColorToken.surface)
        .preferredColorScheme(.light)
        .navigationBarHidden(true)
    }

    private var emailValidation: AuthFieldValidation {
        guard !email.isEmpty else { return .none }
        return isEmailPlausible ? .valid : .invalid
    }

    private var passwordValidation: AuthFieldValidation {
        guard !password.isEmpty else { return .none }
        return AuthPasswordPolicy.isSatisfied(password) ? .valid : .invalid
    }

    private var isEmailPlausible: Bool {
        let e = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !e.isEmpty, e.contains("@") else { return false }
        let parts = e.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, parts[1].contains(".") else { return false }
        return true
    }

    private var isFormValid: Bool {
        isEmailPlausible && AuthPasswordPolicy.isSatisfied(password)
    }

    private func submit() async {
        guard !isSubmitting else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        let ok = auth.storeRegistrationCredentials(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password
        )
        if ok { onSuccess() }
    }
}

#Preview {
    RegisterCredentialsStepView(step: 1, totalSteps: 4, onBack: {}, onSuccess: {})
        .environmentObject(AuthStore())
}
