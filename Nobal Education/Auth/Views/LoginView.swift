import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss

    @State private var email = ""
    @State private var password = ""
    @State private var rememberMe = true
    @State private var isSubmitting = false
    @State private var showPassword = false
    @State private var showForgot = false

    var body: some View {
        VStack(spacing: 0) {
            AuthNavHeader(onBack: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("Войдите в свой аккаунт.")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                        .padding(.top, 14)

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

                    HStack(alignment: .center, spacing: 10) {
                        Button { rememberMe.toggle() } label: {
                            HStack(spacing: 8) {
                                Image(systemName: rememberMe ? "checkmark.square.fill" : "square")
                                    .foregroundColor(rememberMe ? DS.ColorToken.primaryBlue : DS.ColorToken.textSecondary)
                                    .font(.system(size: 18, weight: .regular))
                                Text("Запомнить меня")
                                    .font(.system(size: 12, weight: .regular))
                                    .foregroundStyle(DS.ColorToken.textSecondary)
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button("Забыли пароль?") { showForgot = true }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(DS.ColorToken.primaryBlue)
                            .buttonStyle(.plain)
                    }
                    .padding(.top, 2)

                    Spacer(minLength: 24)

                    Button {
                        Task { await submit() }
                    } label: {
                        Text(isSubmitting ? "Входим..." : "Войти")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(isSubmitting || email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
                    .opacity((isSubmitting || email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty) ? 0.6 : 1)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .background(DS.ColorToken.surface)
        .preferredColorScheme(.light)
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showForgot) {
            ForgotPasswordView()
                .environmentObject(auth)
        }
    }

    private func submit() async {
        guard !isSubmitting else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        _ = await auth.login(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            password: password
        )
    }
}

#Preview {
    NavigationStack {
        LoginView()
            .environmentObject(AuthStore())
    }
}
