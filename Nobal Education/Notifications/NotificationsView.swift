import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @StateObject private var vm = NotificationsViewModel()

    var body: some View {
        VStack(spacing: 0) {
            filterChips
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)

            if let message = vm.errorMessage, vm.items.isEmpty, !vm.isLoading {
                APIStateViews.error(message) {
                    Task { await reload() }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                Spacer()
            } else if vm.items.isEmpty, vm.isLoading {
                Spacer()
                APIStateViews.loading("Загружаем уведомления…")
                Spacer()
            } else if vm.items.isEmpty {
                Spacer()
                Text("Пока нет уведомлений")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(vm.sections, id: \.0) { section, rows in
                            VStack(alignment: .leading, spacing: 12) {
                                Text(section.rawValue)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(DS.ColorToken.textSecondary)
                                    .padding(.horizontal, 4)

                                VStack(spacing: 12) {
                                    ForEach(rows) { item in
                                        notificationCard(item)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Уведомления")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .toolbar {
            if vm.unreadCount > 0 {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Прочитать все") {
                        Task {
                            guard let token = auth.tokens?.accessToken else { return }
                            await vm.markAllRead(accessToken: token)
                        }
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                }
            }
        }
        .task(id: vm.filter) {
            await reload()
        }
        .refreshable {
            await reload()
        }
    }

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(NotificationListFilter.allCases) { f in
                    let selected = vm.filter == f
                    Button {
                        vm.filter = f
                    } label: {
                        Text(f.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(selected ? DS.ColorToken.onPrimary : DS.ColorToken.textPrimary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(selected ? DS.ColorToken.primaryBlue : DS.ColorToken.cardBackground)
                            )
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(selected ? Color.clear : DS.ColorToken.cardStroke, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func notificationCard(_ item: AppNotification) -> some View {
        Button {
            Task {
                guard !item.isRead, let token = auth.tokens?.accessToken else { return }
                await vm.markRead(accessToken: token, id: item.id)
            }
        } label: {
            HStack(alignment: .top, spacing: 14) {
                iconBubble(for: item)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(item.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(DS.ColorToken.textPrimary)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 8)

                        if let d = NotificationDateParsing.parse(item.createdAt) {
                            Text(NotificationRelativeTime.label(for: d))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(DS.ColorToken.textSecondary)
                                .layoutPriority(1)
                        }
                    }

                    Text(item.content)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .multilineTextAlignment(.leading)
                }

                if !item.isRead {
                    Circle()
                        .fill(DS.ColorToken.primaryBlue)
                        .frame(width: 8, height: 8)
                        .padding(.top, 6)
                } else {
                    Color.clear.frame(width: 8, height: 8)
                }
            }
            .padding(16)
            .background(DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func iconBubble(for item: AppNotification) -> some View {
        let spec = iconSpec(for: item)
        return Circle()
            .fill(spec.tint.opacity(0.16))
            .frame(width: 44, height: 44)
            .overlay {
                Image(systemName: spec.systemName)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(spec.tint)
            }
    }

    private func iconSpec(for item: AppNotification) -> (systemName: String, tint: Color) {
        let hint = item.iconType?.lowercased()
        switch hint {
        case "bubble", "message", "chat":
            return ("bubble.left.and.bubble.right.fill", Color(red: 0.2, green: 0.72, blue: 0.67))
        case "alarm", "task":
            return ("alarm.fill", Color.orange.opacity(0.95))
        case "gear", "system":
            return ("gearshape.fill", Color.black.opacity(0.45))
        case "graduationcap", "admission":
            return ("graduationcap.fill", DS.ColorToken.primaryBlue)
        default:
            break
        }

        switch item.category {
        case .admission:
            return ("graduationcap.fill", DS.ColorToken.primaryBlue)
        case .task:
            return ("alarm.fill", Color.orange.opacity(0.95))
        case .system:
            return ("gearshape.fill", Color.black.opacity(0.45))
        }
    }

    private func reload() async {
        guard let token = auth.tokens?.accessToken else { return }
        await vm.load(accessToken: token)
        await mainDashboard.refreshIfPossible(auth: auth)
    }
}

#Preview {
    NavigationStack {
        NotificationsView()
            .environmentObject(AuthStore())
    }
}
