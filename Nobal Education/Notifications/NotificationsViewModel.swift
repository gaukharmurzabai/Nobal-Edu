import Foundation
import Combine

@MainActor
final class NotificationsViewModel: ObservableObject {
    @Published private(set) var items: [AppNotification] = []
    @Published var filter: NotificationListFilter = .all
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var serverUnreadCount: Int = 0

    private let api: NotificationsAPI

    init(api: NotificationsAPI = NotificationsAPI()) {
        self.api = api
    }

    var sections: [(NotificationTimeBucket, [AppNotification])] {
        NotificationGrouping.sections(from: items)
    }

    var unreadCount: Int {
        max(serverUnreadCount, items.filter { !$0.isRead }.count)
    }

    func load(accessToken: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let list = api.list(accessToken: accessToken, filter: filter)
            async let unread = api.unreadCount(accessToken: accessToken)
            items = try await list
            serverUnreadCount = try await unread
        } catch {
            if AppConfig.isAPIBaseURLPlaceholder {
                errorMessage = "API_BASE_URL не настроен."
            } else {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить уведомления."
            }
        }
    }

    func markRead(accessToken: String, id: String) async {
        do {
            try await api.markRead(accessToken: accessToken, id: id)
            if let idx = items.firstIndex(where: { $0.id == id }) {
                items[idx] = items[idx].withRead(true)
            }
            serverUnreadCount = max(0, serverUnreadCount - 1)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось отметить прочитанным."
        }
    }

    func markAllRead(accessToken: String) async {
        do {
            try await api.markAllRead(accessToken: accessToken)
            items = items.map { $0.withRead(true) }
            serverUnreadCount = 0
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось отметить все прочитанными."
        }
    }
}
