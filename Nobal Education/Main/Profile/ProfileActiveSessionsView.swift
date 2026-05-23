import SwiftUI
import UIKit

private struct ActiveSession: Identifiable {
    let id: String
    let device: String
    let icon: String
    let location: String
    let timeAgo: String
    let isCurrent: Bool
}

/// Список активных refresh-сессий с backend + текущее устройство.
struct ProfileActiveSessionsView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var sessions: [ActiveSession] = []
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var isEndingAll = false
    @State private var revokingId: String?

    private let sessionsAPI = SessionsAPI()

    private var current: ActiveSession {
        ActiveSession(
            id: AuthSessionMetadata.storedSessionId ?? "local",
            device: UIDevice.current.model,
            icon: UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone",
            location: "Текущее устройство",
            timeAgo: "Онлайн",
            isCurrent: true
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if isLoading {
                    APIStateViews.sectionLoading("Загружаем сессии…")
                } else if let loadError {
                    APIStateViews.error(loadError) {
                        Task { await loadSessions() }
                    }
                } else {
                    let others = sessions.filter { !$0.isCurrent }

                    VStack(alignment: .leading, spacing: 10) {
                        ProfileSectionTitle(title: "Текущее устройство")
                        sessionCard(sessions.first(where: \.isCurrent) ?? current, showTerminate: false)
                    }

                    if !others.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            ProfileSectionTitle(title: "Другие сессии")
                            ForEach(others) { session in
                                sessionCard(session, showTerminate: true)
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            ProfileSectionTitle(title: "Другие сессии")
                            Text("Других активных входов нет.")
                                .font(.system(size: 13))
                                .foregroundStyle(DS.ColorToken.textSecondary)
                                .padding(.horizontal, 4)
                        }
                    }
                }

                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                    Text("Если вы видите незнакомое устройство, завершите все сессии и смените пароль.")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
                .padding(14)
                .background(DS.ColorToken.primaryBlue.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    Task { await endAllSessions() }
                } label: {
                    HStack(spacing: 8) {
                        if isEndingAll {
                            ProgressView()
                                .tint(.white)
                        }
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text(isEndingAll ? "Выход…" : "Завершить все сессии")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(DS.ColorToken.primaryBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(isEndingAll)
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Активные сессии")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .task { await loadSessions() }
    }

    private func loadSessions() async {
        guard let token = auth.tokens?.accessToken else {
            sessions = [current]
            isLoading = false
            return
        }
        if AppConfig.isAPIBaseURLPlaceholder {
            sessions = [current]
            isLoading = false
            return
        }

        isLoading = true
        loadError = nil
        defer { isLoading = false }

        do {
            let rows = try await sessionsAPI.list(accessToken: token)
            let mapped = rows.map { mapSession($0) }
            if mapped.contains(where: \.isCurrent) {
                sessions = mapped
            } else {
                sessions = [current] + mapped
            }
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить сессии."
            sessions = [current]
        }
    }

    private func mapSession(_ row: AuthSessionOut) -> ActiveSession {
        let trimmed = row.deviceLabel?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let device = trimmed.isEmpty ? platformLabel(row.platform) : trimmed
        let icon = (row.platform ?? "").lowercased().contains("ipad") ? "ipad" : "iphone"
        let created = ISO8601DateFormatter().date(from: row.createdAt) ?? Date()
        let relative = RelativeDateTimeFormatter().localizedString(for: created, relativeTo: Date())
        return ActiveSession(
            id: row.id,
            device: device,
            icon: icon,
            location: platformLabel(row.platform),
            timeAgo: "Вход \(relative)",
            isCurrent: row.isCurrent
        )
    }

    private func platformLabel(_ platform: String?) -> String {
        switch platform?.lowercased() {
        case "ios": return "iOS"
        case "android": return "Android"
        case .some(let p) where !p.isEmpty: return p.capitalized
        default: return "Неизвестная платформа"
        }
    }

    private func revokeSession(_ session: ActiveSession) async {
        guard let token = auth.tokens?.accessToken, !session.isCurrent else { return }
        revokingId = session.id
        defer { revokingId = nil }
        do {
            try await sessionsAPI.revoke(accessToken: token, sessionId: session.id)
            await loadSessions()
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? "Не удалось завершить сессию."
        }
    }

    private func endAllSessions() async {
        isEndingAll = true
        defer { isEndingAll = false }
        await auth.logout()
    }

    private func sessionCard(_ session: ActiveSession, showTerminate: Bool) -> some View {
        HStack(spacing: 14) {
            Image(systemName: session.icon)
                .font(.system(size: 22))
                .foregroundStyle(DS.ColorToken.primaryBlue)
                .frame(width: 40, height: 40)
                .background(DS.ColorToken.primaryBlue.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(session.device)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                    if session.isCurrent {
                        Text("•")
                            .foregroundStyle(Color.green)
                        Text("Онлайн")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.green)
                    }
                }
                Text(session.location)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                if !session.isCurrent {
                    Text(session.timeAgo)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.85))
                }
            }

            Spacer()

            if showTerminate {
                Button {
                    Task { await revokeSession(session) }
                } label: {
                    if revokingId == session.id {
                        ProgressView()
                            .frame(width: 32, height: 32)
                    } else {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.red.opacity(0.85))
                            .frame(width: 32, height: 32)
                            .background(Color.red.opacity(0.08))
                            .clipShape(Circle())
                    }
                }
                .buttonStyle(.plain)
                .disabled(revokingId != nil)
            }
        }
        .padding(16)
        .background(session.isCurrent ? DS.ColorToken.cardBackground : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: session.isCurrent ? ProfileLayout.cardRadius : 0, style: .continuous))
        .overlay {
            if session.isCurrent {
                RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous)
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
            }
        }
    }
}
