import SwiftUI

struct ProfileChangePasswordView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var showCurrent = false
    @State private var showNew = false
    @State private var showConfirm = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var strength: Double {
        let p = newPassword
        if p.isEmpty { return 0 }
        var score = 0.0
        if p.count >= 8 { score += 0.25 }
        if p.count >= 12 { score += 0.15 }
        if p.rangeOfCharacter(from: .decimalDigits) != nil { score += 0.2 }
        if p.rangeOfCharacter(from: .uppercaseLetters) != nil { score += 0.2 }
        if p.rangeOfCharacter(from: CharacterSet(charactersIn: "!@#$%^&*")) != nil { score += 0.2 }
        return min(score, 1)
    }

    private var strengthLabel: String {
        switch strength {
        case 0..<0.35: return "Слабый пароль"
        case 0.35..<0.7: return "Средний пароль"
        default: return "Надёжный пароль"
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                infoCard

                VStack(spacing: 0) {
                    passwordField("Текущий пароль", text: $currentPassword, visible: $showCurrent)
                    ProfileFormDivider()
                    passwordField("Новый пароль", text: $newPassword, visible: $showNew)
                    strengthMeter
                    ProfileFormDivider()
                    passwordField("Подтвердите новый пароль", text: $confirmPassword, visible: $showConfirm)
                }
                .profileCardSurface()

                requirementsBox

                if let errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.red.opacity(0.9))
                }

                ProfileStickyButton(title: "Сохранить пароль", isLoading: isSaving) {
                    Task { await save() }
                }

                HStack(spacing: 0) {
                    footerLink(icon: "clock.arrow.circlepath", title: "История входов")
                    Rectangle().fill(Color.black.opacity(0.1)).frame(width: 1, height: 36)
                    footerLink(icon: "desktopcomputer", title: "Ваши устройства")
                }
                .profileCardSurface(cornerRadius: 14)
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Смена пароля")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
    }

    private var infoCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "lock.rotation")
                .font(.system(size: 28))
                .foregroundStyle(DS.ColorToken.primaryBlue)
            Text("Используйте надёжный пароль, который вы не применяете на других сайтах.")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .padding(16)
        .profileCardSurface(cornerRadius: 14)
    }

    private func passwordField(_ title: String, text: Binding<String>, visible: Binding<Bool>) -> some View {
        HStack {
            Group {
                if visible.wrappedValue {
                    TextField(title, text: text)
                } else {
                    SecureField(title, text: text)
                }
            }
            .font(.system(size: 16))
            .foregroundStyle(DS.ColorToken.textPrimary)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()

            Button {
                visible.wrappedValue.toggle()
            } label: {
                Image(systemName: visible.wrappedValue ? "eye.slash" : "eye")
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    private var strengthMeter: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.08)).frame(height: 4)
                    Capsule()
                        .fill(DS.ColorToken.primaryBlue)
                        .frame(width: geo.size.width * strength, height: 4)
                }
            }
            .frame(height: 4)

            HStack {
                Text(strengthLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                Spacer()
                Text("\(Int(strength * 100))%")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    private var requirementsBox: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(DS.ColorToken.primaryBlue)
            Text("Минимум 8 символов, заглавная буква, цифра и специальный символ.")
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DS.ColorToken.primaryBlue.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func footerLink(icon: String, title: String) -> some View {
        Button(action: {}) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }

    private func save() async {
        errorMessage = nil
        guard !currentPassword.isEmpty, !newPassword.isEmpty else {
            errorMessage = "Заполните все поля."
            return
        }
        guard newPassword == confirmPassword else {
            errorMessage = "Пароли не совпадают."
            return
        }
        isSaving = true
        let ok = await auth.changePassword(old: currentPassword, new: newPassword)
        isSaving = false
        if ok {
            currentPassword = ""
            newPassword = ""
            confirmPassword = ""
        } else {
            errorMessage = auth.lastErrorMessage ?? "Не удалось сменить пароль."
        }
    }
}
