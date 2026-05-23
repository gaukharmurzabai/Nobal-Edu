import SwiftUI

private enum ProfileDestination: Hashable {
    case settings
    case personalInfo
    case admissionSettings
    case documents
    case roadmaps
    case news
    case notifications
    case privacy
    case help
    case about
}

struct ProfileTabView: View {
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @EnvironmentObject private var shellUI: MainShellUIState
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header

                    profileCard
                        .padding(.top, 12)

                    primaryMenu
                        .padding(.top, 28)

                    secondaryMenu
                        .padding(.top, 16)

                    logoutButton
                        .padding(.top, 28)

                    Text(ProfileAppInfo.versionLine)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 20)
                }
                .padding(.horizontal, ProfileLayout.horizontalPadding)
                .padding(.top, 8)
                .mainTabBottomPadding()
            }
            .scrollIndicators(.hidden)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DS.ColorToken.surface)
            .navigationDestination(for: ProfileDestination.self) { destination in
                switch destination {
                case .settings:
                    ProfileSettingsView()
                case .personalInfo:
                    ProfilePersonalInfoView()
                case .admissionSettings:
                    ProfileAdmissionSettingsView()
                case .documents:
                    ProfileDocumentStorageView()
                case .roadmaps:
                    RoadmapsListView()
                case .news:
                    NewsListView()
                case .notifications:
                    ProfileNotificationsSettingsView()
                case .privacy:
                    ProfilePrivacyView()
                case .help:
                    ProfileHelpView()
                case .about:
                    ProfileAboutView()
                }
            }
        }
    }

    private var displayName: String {
        let raw = mainDashboard.profile?.fullName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !raw.isEmpty { return raw }
        return "Пользователь"
    }

    private var displayEmail: String {
        let raw = mainDashboard.profile?.email.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !raw.isEmpty { return raw }
        return "—"
    }

    private var isPremium: Bool {
        let role = mainDashboard.profile?.role.lowercased() ?? ""
        return role.contains("premium") || role.contains("admin")
    }

    private var header: some View {
        HStack(alignment: .center) {
            Text("Профиль")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            Spacer()

            Button {
                path.append(ProfileDestination.settings)
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textPrimary.opacity(0.65))
                    .frame(width: 44, height: 44)
                    .background(DS.ColorToken.cardBackground)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
                    )
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var profileCard: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack(alignment: .bottomTrailing) {
                ProfileAvatarView(
                    avatarUrl: mainDashboard.profile?.avatarUrl,
                    userId: mainDashboard.profile?.id,
                    size: 72
                )

                Button {
                    path.append(ProfileDestination.personalInfo)
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(DS.ColorToken.primaryBlue)
                        .clipShape(Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .offset(x: 4, y: 4)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(displayName)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textPrimary)

                Text(displayEmail)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                Text(isPremium ? "Премиум-пользователь" : "Пользователь")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(DS.ColorToken.primaryBlue.opacity(0.12))
                    .clipShape(Capsule())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [
                    Color.white,
                    DS.ColorToken.primaryBlue.opacity(0.06),
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(DS.ColorToken.primaryBlue.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 14, x: 0, y: 6)
    }

    private var primaryMenu: some View {
        ProfileMenuCard {
            ProfileMenuButton(icon: "person", title: "Личная информация") {
                path.append(ProfileDestination.personalInfo)
            }
            ProfileMenuDivider()
            ProfileMenuButton(icon: "star.circle", title: "Настройки поступления") {
                path.append(ProfileDestination.admissionSettings)
            }
            ProfileMenuDivider()
            ProfileMenuButton(icon: "folder", title: "Хранилище документов") {
                path.append(ProfileDestination.documents)
            }
            ProfileMenuDivider()
            ProfileMenuButton(icon: "map", title: "Мой путь поступления") {
                shellUI.selectedTab = .navigator
            }
            ProfileMenuDivider()
            ProfileMenuButton(icon: "newspaper", title: "Новости и события") {
                path.append(ProfileDestination.news)
            }
            ProfileMenuDivider()
            ProfileMenuButton(icon: "bell", title: "Уведомления и звуки") {
                path.append(ProfileDestination.notifications)
            }
            ProfileMenuDivider()
            ProfileMenuButton(icon: "lock", title: "Конфиденциальность") {
                path.append(ProfileDestination.privacy)
            }
        }
    }

    private var secondaryMenu: some View {
        ProfileMenuCard {
            ProfileMenuButton(icon: "questionmark.circle", title: "Помощь и вопросы") {
                path.append(ProfileDestination.help)
            }
            ProfileMenuDivider()
            ProfileMenuButton(icon: "info.circle", title: "Про Nobal Education") {
                path.append(ProfileDestination.about)
            }
        }
    }

    private var logoutButton: some View {
        Button {
            Task { await auth.logout() }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 16, weight: .medium))
                Text("Выйти")
                    .font(.system(size: 16, weight: .medium))
            }
            .foregroundStyle(Color.red.opacity(0.9))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ProfileTabView()
        .environmentObject(AuthStore())
        .environmentObject(MainDashboardStore())
}
