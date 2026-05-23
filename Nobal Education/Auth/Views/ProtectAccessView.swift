import SwiftUI

struct ProtectAccessView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var mode: Mode = .unlock
    @State private var entered: String = ""
    @State private var newPasscode: String = ""
    @State private var confirm: String = ""
    @State private var isConfirming = false
    @State private var lastError: String?
    @State private var isFaceIDChecking = false
    @State private var showForgotPasscode = false

    enum Mode {
        case unlock
        case setup
    }

    var body: some View {
        Group {
            if auth.hasPasscode {
                unlockView
            } else {
                setupView
            }
        }
        .onAppear {
            mode = auth.hasPasscode ? .unlock : .setup
        }
        .navigationDestination(isPresented: $showForgotPasscode) {
            ForgotPasscodeView()
                .environmentObject(auth)
        }
    }

    private var unlockView: some View {
        VStack(spacing: 0) {
            AuthNavHeader(onBack: nil)

            VStack(alignment: .leading, spacing: 18) {
                Text("Введите свой код‑пароль")
                    .font(.system(size: 26, weight: .semibold))
                    .padding(.top, 14)

                Text("Введите 4‑значный код‑пароль, чтобы\nполучить доступ к вашему аккаунту.")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(.black.opacity(0.55))

                PasscodeDotsView(count: 4, filled: entered.count)
                    .padding(.top, 8)

                if let lastError {
                    Text(lastError)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.red.opacity(0.85))
                }

                PasscodeKeypadView(
                    onDigit: { addUnlockDigit($0) },
                    onDelete: { deleteUnlockDigit() }
                )
                .padding(.top, 6)

                Button("Забыли код?") {
                    showForgotPasscode = true
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(DS.ColorToken.primaryBlue)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
        }
        .background(DS.ColorToken.cardBackground)
        .navigationBarBackButtonHidden(true)
    }

    private var setupView: some View {
        VStack(spacing: 0) {
            AuthNavHeader(onBack: nil)

            VStack(alignment: .leading, spacing: 18) {
                Text(isConfirming ? "Повторите свой код‑пароль" : "Создайте свой код‑пароль")
                    .font(.system(size: 26, weight: .semibold))
                    .padding(.top, 14)

                Text("Введите 4‑значный код для входа в приложение.")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(.black.opacity(0.55))

                PasscodeDotsView(count: 4, filled: currentSetupValue.count)
                    .padding(.top, 8)

                if let lastError {
                    Text(lastError)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.red.opacity(0.85))
                }

                PasscodeKeypadView(
                    onDigit: { addSetupDigit($0) },
                    onDelete: { deleteSetupDigit() }
                )
                .padding(.top, 6)

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
        }
        .background(DS.ColorToken.cardBackground)
        .navigationBarBackButtonHidden(true)
    }

    private var currentSetupValue: String {
        isConfirming ? confirm : newPasscode
    }

    private func addUnlockDigit(_ digit: Int) {
        guard entered.count < 4 else { return }
        lastError = nil
        entered.append(String(digit))
        if entered.count == 4 {
            switch auth.verifyPasscode(entered) {
            case .success:
                auth.markAccessProtectionCompleted()
            case .failure(let message):
                lastError = message
                entered = ""
            case .locked(let seconds):
                lastError = "Слишком много попыток. Повторите через \(seconds) сек."
                entered = ""
            }
        }
    }

    private func deleteUnlockDigit() {
        if !entered.isEmpty { entered.removeLast() }
    }

    private func addSetupDigit(_ digit: Int) {
        guard (0...9).contains(digit) else { return }
        lastError = nil

        if isConfirming {
            guard confirm.count < 4 else { return }
            confirm.append(String(digit))
            if confirm.count == 4 {
                if confirm == newPasscode {
                    do {
                        try auth.setPasscode(newPasscode)
                        auth.setAccessProtection(enabled: true)
                        auth.markAccessProtectionCompleted()
                    } catch let error as PasscodeSecurityError {
                        lastError = error.localizedDescription
                        newPasscode = ""
                        confirm = ""
                        isConfirming = false
                    } catch {
                        lastError = "Не удалось сохранить код‑пароль."
                        newPasscode = ""
                        confirm = ""
                        isConfirming = false
                    }
                } else {
                    lastError = "Коды не совпадают. Создайте заново."
                    newPasscode = ""
                    confirm = ""
                    isConfirming = false
                }
            }
        } else {
            guard newPasscode.count < 4 else { return }
            newPasscode.append(String(digit))
            if newPasscode.count == 4 {
                isConfirming = true
            }
        }
    }

    private func deleteSetupDigit() {
        if isConfirming {
            if !confirm.isEmpty { confirm.removeLast() }
        } else {
            if !newPasscode.isEmpty { newPasscode.removeLast() }
        }
    }

    private func tryFaceID() async {
        guard !isFaceIDChecking else { return }
        isFaceIDChecking = true
        defer { isFaceIDChecking = false }
        let ok = await auth.unlockWithBiometrics()
        if ok {
            auth.markAccessProtectionCompleted()
        } else {
            lastError = "Face ID недоступен."
        }
    }
}

#Preview {
    NavigationStack {
        ProtectAccessView()
            .environmentObject(AuthStore())
    }
}

