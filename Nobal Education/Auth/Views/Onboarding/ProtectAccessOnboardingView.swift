import SwiftUI

struct ProtectAccessOnboardingView: View {
    @EnvironmentObject private var auth: AuthStore

    let step: Int
    let totalSteps: Int
    let onBack: () -> Void
    let onFaceIDAndPasscode: () -> Void
    let onPasscodeOnly: () -> Void

    @State private var isFaceIDChecking = false

    var body: some View {
        VStack(spacing: 0) {
            ProgressHeader(step: step, totalSteps: totalSteps, onBack: onBack)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Защитите свой доступ")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundColor(.black)
                        .padding(.top, 20)

                    Text("Выберите способ разблокировки и входа в приложение Nobal Education.")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundColor(.black.opacity(0.55))
                        .padding(.top, 10)

                    VStack(spacing: 0) {
                        optionRow(
                            icon: "faceid",
                            title: "Face ID & Код‑пароль",
                            action: { Task { await selectFaceIDAndPasscode() } }
                        )

                        Divider()
                            .padding(.leading, 52)

                        optionRow(
                            icon: "circle.grid.3x3.fill",
                            title: "Код‑пароль",
                            action: onPasscodeOnly
                        )
                    }
                    .padding(.top, 28)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .background(DS.ColorToken.cardBackground)
        .navigationBarHidden(true)
        .disabled(isFaceIDChecking)
    }

    private func selectFaceIDAndPasscode() async {
        guard !isFaceIDChecking else { return }
        isFaceIDChecking = true
        defer { isFaceIDChecking = false }
        _ = await auth.unlockWithBiometrics()
        onFaceIDAndPasscode()
    }

    @ViewBuilder
    private func optionRow(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .regular))
                    .foregroundColor(.black.opacity(0.75))
                    .frame(width: 28, height: 28)

                Text(title)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(.black.opacity(0.85))

                Spacer()
            }
            .padding(.vertical, 18)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ProtectAccessOnboardingView(
        step: 2,
        totalSteps: 4,
        onBack: {},
        onFaceIDAndPasscode: {},
        onPasscodeOnly: {}
    )
    .environmentObject(AuthStore())
}
