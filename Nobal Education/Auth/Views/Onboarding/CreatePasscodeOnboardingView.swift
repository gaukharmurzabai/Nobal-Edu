import SwiftUI

struct CreatePasscodeOnboardingView: View {
    let step: Int
    let totalSteps: Int
    @Binding var passcode: String
    let onBack: () -> Void
    let onDone: () -> Void

    @State private var confirm: String = ""
    @State private var isConfirming = false

    init(
        step: Int,
        totalSteps: Int,
        passcode: Binding<String>,
        onBack: @escaping () -> Void,
        onDone: @escaping () -> Void,
        previewIsConfirming: Bool = false,
        previewConfirm: String = ""
    ) {
        self.step = step
        self.totalSteps = totalSteps
        self._passcode = passcode
        self.onBack = onBack
        self.onDone = onDone
        _isConfirming = State(initialValue: previewIsConfirming)
        _confirm = State(initialValue: previewConfirm)
    }

    private let subtitle = "Этот код будет использоваться для входа и доступа к приложению, поэтому не сообщайте его никому."

    var body: some View {
        VStack(spacing: 0) {
            ProgressHeader(step: step, totalSteps: totalSteps, onBack: onBack)

            VStack(alignment: .leading, spacing: 0) {
                Text(isConfirming ? "Повторите свой код‑пароль" : "Создайте свой код‑пароль")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(.black)
                    .padding(.top, 20)

                Text(subtitle)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.black.opacity(0.55))
                    .padding(.top, 10)

                PasscodeDotsView(count: 4, filled: currentValue.count)
                    .padding(.top, 36)

                PasscodeKeypadView(
                    onDigit: { addDigit($0) },
                    onDelete: { deleteDigit() }
                )
                .padding(.top, 28)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
        }
        .background(DS.ColorToken.cardBackground)
        .navigationBarHidden(true)
    }

    private var currentValue: String {
        isConfirming ? confirm : passcode
    }

    private func addDigit(_ digit: Int) {
        guard (0...9).contains(digit) else { return }
        if isConfirming {
            guard confirm.count < 4 else { return }
            confirm.append(String(digit))
            if confirm.count == 4 {
                if confirm == passcode {
                    onDone()
                } else {
                    passcode = ""
                    confirm = ""
                    isConfirming = false
                }
            }
        } else {
            guard passcode.count < 4 else { return }
            passcode.append(String(digit))
            if passcode.count == 4 {
                isConfirming = true
            }
        }
    }

    private func deleteDigit() {
        if isConfirming {
            if !confirm.isEmpty { confirm.removeLast() }
        } else {
            if !passcode.isEmpty { passcode.removeLast() }
        }
    }
}

#Preview("Create") {
    struct Host: View {
        @State private var passcode = ""
        var body: some View {
            CreatePasscodeOnboardingView(
                step: 3, totalSteps: 4, passcode: $passcode, onBack: {}, onDone: {}
            )
        }
    }
    return Host()
}
