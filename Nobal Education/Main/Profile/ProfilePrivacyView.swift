import SwiftUI

struct ProfilePrivacyView: View {
    @EnvironmentObject private var auth: AuthStore
    @AppStorage("profile.biometricsEnabled") private var biometricsEnabled = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                securityStatusCard

                VStack(alignment: .leading, spacing: 10) {
                    ProfileSectionTitle(title: "Настройки входа")
                    ProfileMenuCard {
                        ProfileMenuLink(icon: "key.fill", title: "Смена пароля", subtitle: "Изменён 3 месяца назад") {
                            ProfileChangePasswordView()
                        }
                        ProfileMenuDivider()
                        HStack(spacing: 14) {
                            Image(systemName: "shield.lefthalf.filled")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(DS.ColorToken.primaryBlue)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Двухфакторная аутентификация")
                                    .font(.system(size: 16, weight: .regular))
                                    .foregroundStyle(DS.ColorToken.textPrimary)
                                Text("Включено")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Color.green)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.black.opacity(0.22))
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        ProfileMenuDivider()
                        ProfileToggleRow(
                            icon: "faceid",
                            title: "Face ID / Touch ID",
                            isOn: Binding(
                                get: { biometricsEnabled || auth.isAccessProtectionEnabled },
                                set: { newValue in
                                    biometricsEnabled = newValue
                                    auth.setAccessProtection(enabled: newValue)
                                }
                            )
                        )
                        ProfileMenuDivider()
                        ProfileMenuLink(icon: "desktopcomputer", title: "Устройства и сессии", subtitle: "3 активных устройства") {
                            ProfileActiveSessionsView()
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    ProfileSectionTitle(title: "Опасная зона")
                    Button(action: {}) {
                        HStack(spacing: 14) {
                            Image(systemName: "trash.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(Color.red.opacity(0.85))
                                .frame(width: 24)
                            Text("Удаление аккаунта")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Color.red.opacity(0.9))
                            Spacer()
                        }
                        .padding(16)
                        .background(DS.ColorToken.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous)
                                .stroke(Color.red.opacity(0.15), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Конфиденциальность")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .onAppear {
            biometricsEnabled = auth.isAccessProtectionEnabled
        }
    }

    private var securityStatusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(DS.ColorToken.primaryBlue)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Ваш аккаунт в безопасности")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                    Text("Мы регулярно проверяем активность и защищаем ваши данные.")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
            }

            Text("Защищено")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.green)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.green.opacity(0.12))
                .clipShape(Capsule())
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [DS.ColorToken.cardBackground, DS.ColorToken.primaryBlue.opacity(0.12)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous)
                .stroke(DS.ColorToken.primaryBlue.opacity(0.12), lineWidth: 1)
        )
    }
}
