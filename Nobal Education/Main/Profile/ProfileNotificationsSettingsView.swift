import SwiftUI

struct ProfileNotificationsSettingsView: View {
    @AppStorage("profile.notifications.master") private var masterEnabled = true
    @AppStorage("profile.notifications.push") private var pushEnabled = true
    @AppStorage("profile.notifications.email") private var emailEnabled = true
    @AppStorage("profile.notifications.sms") private var smsEnabled = false
    @AppStorage("profile.notifications.deadlines") private var deadlines = true
    @AppStorage("profile.notifications.roadmap") private var roadmap = true
    @AppStorage("profile.notifications.messages") private var messages = true
    @AppStorage("profile.notifications.universityNews") private var universityNews = true
    @AppStorage("profile.notifications.security") private var security = true
    @AppStorage("profile.notifications.updates") private var appUpdates = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ProfileMenuCard {
                    HStack(spacing: 14) {
                        Image(systemName: "bell.badge.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(DS.ColorToken.primaryBlue)
                        Text("Разрешить уведомления")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(DS.ColorToken.textPrimary)
                        Spacer()
                        Toggle("", isOn: $masterEnabled)
                            .labelsHidden()
                            .tint(DS.ColorToken.primaryBlue)
                    }
                    .padding(16)
                }

                notificationSection(title: "Типы оповещений") {
                    ProfileToggleRow(icon: "iphone", title: "Уведомления на телефон", isOn: $pushEnabled)
                    ProfileMenuDivider()
                    ProfileToggleRow(icon: "envelope.fill", title: "Почта", isOn: $emailEnabled)
                    ProfileMenuDivider()
                    ProfileToggleRow(icon: "message.fill", title: "СМС", isOn: $smsEnabled)
                }

                notificationSection(title: "Учебный процесс") {
                    ProfileToggleRow(icon: "calendar.badge.clock", title: "Дедлайны задач", isOn: $deadlines)
                    ProfileMenuDivider()
                    ProfileToggleRow(icon: "map.fill", title: "Изменения в роудмапе", isOn: $roadmap, iconTint: .orange)
                    ProfileMenuDivider()
                    ProfileToggleRow(icon: "bubble.left.and.bubble.right.fill", title: "Новые сообщения", isOn: $messages, iconTint: .green)
                    ProfileMenuDivider()
                    ProfileToggleRow(icon: "building.columns.fill", title: "Новости университетов", isOn: $universityNews, iconTint: .purple)
                }

                notificationSection(title: "Системные") {
                    ProfileToggleRow(icon: "lock.shield.fill", title: "Безопасность и вход", isOn: $security)
                    ProfileMenuDivider()
                    ProfileToggleRow(icon: "arrow.down.circle.fill", title: "Обновления приложения", isOn: $appUpdates)
                }

                Text("Настройки ниже сохраняются на устройстве. Список уведомлений с сервера — в центре уведомлений.")
                    .font(.system(size: 12))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                NavigationLink {
                    NotificationsView()
                } label: {
                    HStack {
                        Text("Открыть центр уведомлений")
                            .font(.system(size: 15, weight: .medium))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.black.opacity(0.22))
                    }
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DS.ColorToken.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous)
                            .stroke(DS.ColorToken.primaryBlue.opacity(0.2), lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                }
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Уведомления и звуки")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .onChange(of: pushEnabled) { _, enabled in
            if enabled {
                Task { await PushNotificationService.shared.requestAuthorizationAndRegister() }
            }
        }
        .onChange(of: masterEnabled) { _, enabled in
            if enabled {
                Task { await PushNotificationService.shared.requestAuthorizationAndRegister() }
            }
        }
    }

    private func notificationSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ProfileSectionTitle(title: title)
            ProfileMenuCard {
                content()
            }
        }
    }
}
