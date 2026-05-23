import Foundation
import SwiftUI

/// Чат студента с кондуктором: `GET/POST /api/v1/messages/conversations/my`.
@MainActor
final class ConductorChatStore: ObservableObject {
    @Published private(set) var messages: [ChatMessage] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var conversationId: String?

    private let api: MessagesAPI
    private var pollTask: Task<Void, Never>?

    init(api: MessagesAPI = MessagesAPI()) {
        self.api = api
    }

    deinit {
        pollTask?.cancel()
    }

    func startPolling(auth: AuthStore, intervalSeconds: UInt64 = 8) {
        stopPolling()
        pollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: intervalSeconds * 1_000_000_000)
                await refreshSilently(auth: auth)
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    var lastIncomingPreview: String? {
        messages.last(where: { !$0.isOutgoing })?.text
    }

    func load(auth: AuthStore) async {
        guard let token = auth.tokens?.accessToken,
              let userId = auth.currentUserId else {
            errorMessage = "Войдите в аккаунт."
            return
        }
        if AppConfig.isAPIBaseURLPlaceholder {
            errorMessage = "API_BASE_URL не настроен. Укажите URL сервера в Info.plist."
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let convoResp = try await api.myConversation(accessToken: token)
            guard let convo = convoResp.data else {
                errorMessage = "Не удалось открыть чат с консультантом."
                return
            }
            conversationId = convo.id

            let list = try await api.listMessages(accessToken: token, conversationId: convo.id)
            messages = mapMessages(list.data, currentUserId: userId)

            try? await api.markRead(accessToken: token, conversationId: convo.id)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить сообщения."
        }
    }

    /// Обновление без спиннера — для polling и возврата в чат.
    func refreshSilently(auth: AuthStore) async {
        guard let token = auth.tokens?.accessToken,
              let userId = auth.currentUserId,
              !AppConfig.isAPIBaseURLPlaceholder else { return }

        let convoId = conversationId
        do {
            let resolvedConvoId: String
            if let convoId {
                resolvedConvoId = convoId
            } else {
                guard let convo = try await api.myConversation(accessToken: token).data else { return }
                conversationId = convo.id
                resolvedConvoId = convo.id
            }

            let list = try await api.listMessages(accessToken: token, conversationId: resolvedConvoId)
            let mapped = mapMessages(list.data, currentUserId: userId)
            if mapped.count != messages.count || mapped.last?.id != messages.last?.id {
                messages = mapped
            }
            try? await api.markRead(accessToken: token, conversationId: resolvedConvoId)
        } catch {
            // Тихо — polling не должен затирать UI ошибкой.
        }
    }

    func send(auth: AuthStore, text: String) async -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        guard let token = auth.tokens?.accessToken,
              let userId = auth.currentUserId else {
            errorMessage = "Сессия истекла."
            return false
        }

        if conversationId == nil {
            await load(auth: auth)
            guard conversationId != nil else { return false }
        }

        guard let conversationId else { return false }

        do {
            let resp = try await api.sendMessage(
                accessToken: token,
                conversationId: conversationId,
                text: trimmed
            )
            if let msg = resp.data {
                messages.append(mapMessage(msg, currentUserId: userId, daySeparator: nil))
            }
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось отправить сообщение."
            return false
        }
    }

    private func mapMessages(_ rows: [MessageOut], currentUserId: String) -> [ChatMessage] {
        let sorted = rows.sorted { lhs, rhs in
            let dl = lhs.createdAt.flatMap(CalendarEventDateParser.parse) ?? .distantPast
            let dr = rhs.createdAt.flatMap(CalendarEventDateParser.parse) ?? .distantPast
            return dl < dr
        }

        var out: [ChatMessage] = []
        var lastDay: Date?
        let cal = AppCalendar.ru

        for row in sorted {
            let created = row.createdAt.flatMap(CalendarEventDateParser.parse) ?? Date()
            let day = cal.startOfDay(for: created)
            var separator: String?
            if let previous = lastDay {
                if !cal.isDate(day, inSameDayAs: previous) {
                    separator = daySeparatorTitle(for: day)
                    lastDay = day
                }
            } else {
                separator = daySeparatorTitle(for: day)
                lastDay = day
            }
            out.append(mapMessage(row, currentUserId: currentUserId, daySeparator: separator))
        }
        return out
    }

    private func mapMessage(
        _ row: MessageOut,
        currentUserId: String,
        daySeparator: String?
    ) -> ChatMessage {
        let created = row.createdAt.flatMap(CalendarEventDateParser.parse) ?? Date()
        let isOutgoing = row.senderId == currentUserId
        return ChatMessage(
            id: row.id,
            text: row.body,
            isOutgoing: isOutgoing,
            time: CalendarFormatters.time.string(from: created),
            daySeparator: daySeparator
        )
    }

    private func daySeparatorTitle(for day: Date) -> String {
        let cal = AppCalendar.ru
        if cal.isDateInToday(day) { return "Сегодня" }
        if cal.isDateInYesterday(day) { return "Вчера" }
        return CalendarFormatters.weekdayLongDate.string(from: day)
    }
}
