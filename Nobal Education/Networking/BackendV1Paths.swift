import Foundation

/// Path prefixes for Nobal EduConductor API v1 (`message.txt` OpenAPI).
/// Используй эти константы в `*API.swift`, чтобы не расходиться с Docker/OpenAPI.
enum BackendV1Paths {
    enum Auth {
        static let register = "/api/v1/auth/register"
        static let login = "/api/v1/auth/login"
        static let refresh = "/api/v1/auth/refresh"
        static let logout = "/api/v1/auth/logout"
        static let forgotPassword = "/api/v1/auth/forgot-password"
        static let resetPassword = "/api/v1/auth/reset-password"
        static let changePassword = "/api/v1/auth/change-password"
        static let sessions = "/api/v1/auth/sessions"
        static func session(id: String) -> String { "/api/v1/auth/sessions/\(id)" }
    }

    enum Devices {
        static let register = "/api/v1/devices/register"
    }

    enum Users {
        static let me = "/api/v1/users/me"
        static let avatar = "/api/v1/users/me/avatar"
        /// Assigned deployment conductor (`CONDUCTOR_EMAIL` on backend).
        static let conductor = "/api/v1/conductor"
    }

    enum Notifications {
        static let list = "/api/v1/notifications"
        static let unreadCount = "/api/v1/notifications/unread-count"
        static func markRead(id: String) -> String { "/api/v1/notifications/\(id)/read" }
        static let markAllRead = "/api/v1/notifications/read-all"
    }

    enum Calendar {
        static let events = "/api/v1/calendar"
        static func event(id: String) -> String { "/api/v1/calendar/\(id)" }
    }

    enum Alumni {
        static let stories = "/api/v1/alumni"
        static func story(id: String) -> String { "/api/v1/alumni/\(id)" }
    }

    enum FAQ {
        static let list = "/api/v1/faqs"
    }

    enum Universities {
        static let list = "/api/v1/universities"
        static func detail(id: String) -> String { "/api/v1/universities/\(id)" }
    }

    enum Roadmaps {
        static let list = "/api/v1/roadmaps"
        static func detail(id: String) -> String { "/api/v1/roadmaps/\(id)" }
        static func assign(id: String) -> String { "/api/v1/roadmaps/\(id)/assign" }
    }

    enum Appointments {
        static let list = "/api/v1/appointments"
        static let my = "/api/v1/appointments/my"
        static let slots = "/api/v1/appointments/slots"
        static func cancel(id: String) -> String { "/api/v1/appointments/\(id)/cancel" }
    }

    enum News {
        static let list = "/api/v1/news"
        static func detail(id: String) -> String { "/api/v1/news/\(id)" }
    }

    enum Tasks {
        static let personal = "/api/v1/tasks/personal"
        static func task(id: String) -> String { "/api/v1/tasks/\(id)" }
        static func status(id: String) -> String { "/api/v1/tasks/\(id)/status" }
    }

    enum Messages {
        static let conversations = "/api/v1/messages/conversations"
        static let myConversations = "/api/v1/messages/conversations/my"
        static func messages(convoId: String) -> String { "/api/v1/messages/conversations/\(convoId)/messages" }
        static func markRead(convoId: String) -> String { "/api/v1/messages/conversations/\(convoId)/read" }
    }

    enum Students {
        static func profile(studentId: String) -> String { "/api/v1/students/\(studentId)/profile" }
        static func documents(studentId: String) -> String { "/api/v1/students/\(studentId)/documents" }
        static func document(studentId: String, docType: String) -> String {
            "/api/v1/students/\(studentId)/documents/\(docType)"
        }
        static func tasks(studentId: String) -> String { "/api/v1/students/\(studentId)/tasks" }
        static func roadmaps(studentId: String) -> String { "/api/v1/students/\(studentId)/roadmaps" }
        static func dashboard(studentId: String) -> String { "/api/v1/students/\(studentId)/dashboard" }
    }

    /// Docker OpenAPI-да жоқ UI блоктары → `LocalOfflineFeature` + SwiftData.
    /// Тексеру: `curl http://localhost:8000/api/openapi.json`
    enum NotInOpenAPI {
        /// `LocalOfflineFeature` тізімі — жалғы offline қабат.
        static var localFeatures: [LocalOfflineFeature] { LocalOfflineFeature.allCases }
    }
}
