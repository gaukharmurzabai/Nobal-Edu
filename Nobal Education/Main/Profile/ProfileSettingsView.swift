import SwiftUI

enum ProfileAppearance: String, CaseIterable, Identifiable {
    case light
    case dark
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: return "Светлая"
        case .dark: return "Тёмная"
        case .system: return "Системная"
        }
    }

    var iconName: String {
        switch self {
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        case .system: return "circle.lefthalf.filled"
        }
    }
}

struct ProfileSettingsView: View {
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @AppStorage("profile.appearance") private var appearanceRaw = ProfileAppearance.dark.rawValue
    @AppStorage("profile.autoThemeSwitch") private var autoThemeSwitch = false
    @AppStorage("profile.highContrast") private var highContrast = false

    private var appearance: ProfileAppearance {
        get { ProfileAppearance(rawValue: appearanceRaw) ?? .light }
        set { appearanceRaw = newValue.rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                appearanceSection
                parametersSection
                generalSection
                accountCard
                Text(ProfileAppInfo.copyrightLine)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Настройки")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
    }

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Оформление")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            HStack(spacing: 10) {
                ForEach(ProfileAppearance.allCases) { mode in
                    appearanceCard(mode)
                }
            }
        }
    }

    private func appearanceCard(_ mode: ProfileAppearance) -> some View {
        let selected = appearance == mode
        return Button {
            appearanceRaw = mode.rawValue
        } label: {
            VStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(mode == .dark ? Color(white: 0.15) : DS.ColorToken.elevatedSurface)
                        .frame(height: 72)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(selected ? DS.ColorToken.primaryBlue : DS.ColorToken.separator, lineWidth: selected ? 2 : 1)
                        )
                        .overlay {
                            Image(systemName: mode.iconName)
                                .font(.system(size: 22))
                                .foregroundStyle(mode == .dark ? .white.opacity(0.8) : DS.ColorToken.primaryBlue.opacity(0.5))
                        }

                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(DS.ColorToken.primaryBlue)
                            .background(Circle().fill(DS.ColorToken.surface).padding(2))
                            .offset(x: 6, y: -6)
                    }
                }

                Text(mode.title)
                    .font(.system(size: 12, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? DS.ColorToken.primaryBlue : DS.ColorToken.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var parametersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Параметры")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

                ProfileMenuCard {
                ProfileToggleRow(icon: "arrow.triangle.2.circlepath", title: "Автоматическое переключение", isOn: $autoThemeSwitch)
                Text("Включите, чтобы тема следовала настройкам iOS (светлая/тёмная). Иначе используется выбор выше.")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                ProfileMenuDivider()
                VStack(spacing: 0) {
                    ProfileToggleRow(icon: "circle.lefthalf.filled", title: "Высокий контраст", isOn: $highContrast)
                    Text("Улучшает читаемость текста и элементов интерфейса.")
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 14)
                }
            }
        }
    }

    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Основные")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            ProfileMenuCard {
                generalRow(label: "Язык", value: "Русский")
                ProfileMenuDivider()
                generalRow(label: "Регион", value: "Казахстан")
                ProfileMenuDivider()
                generalRow(label: "Использование данных", value: "2.4 ГБ")
            }
        }
    }

    private func generalRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(DS.ColorToken.textPrimary)
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color(uiColor: .tertiaryLabel))
                .padding(.leading, 6)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    private var accountCard: some View {
        HStack(spacing: 14) {
            ProfileAvatarView(
                avatarUrl: mainDashboard.profile?.avatarUrl,
                userId: mainDashboard.profile?.id,
                size: 48
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(mainDashboard.profile?.fullName ?? "Пользователь")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                    .lineLimit(1)
                Text(mainDashboard.profile?.email ?? "—")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            NavigationLink {
                ProfilePersonalInfoView()
            } label: {
                Text("Управлять")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(DS.ColorToken.primaryBlue.opacity(0.1))
                    .clipShape(Capsule())
                    .contentShape(Capsule())
            }
        }
        .padding(16)
        .background(DS.ColorToken.elevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous)
                .stroke(DS.ColorToken.separator, lineWidth: 1)
        )
        .padding(.top, 8)
    }
}

#Preview {
    NavigationStack {
        ProfileSettingsView()
            .environmentObject(MainDashboardStore())
    }
}
