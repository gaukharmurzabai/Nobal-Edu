import Foundation

// MARK: - API request bodies

struct EmptyJSON: Encodable, Sendable {}

// MARK: - Domain

enum NotificationCategory: String, Codable, Sendable, CaseIterable {
    case admission
    case task
    case system
}

enum NotificationListFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case admission
    case task
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "Все"
        case .admission: "Поступление"
        case .task: "Задачи"
        case .system: "Системные"
        }
    }

    var queryParameter: String? {
        switch self {
        case .all:
            return nil
        case .admission, .task, .system:
            return rawValue
        }
    }
}

enum NotificationTimeBucket: String, Sendable, Hashable {
    case today = "Сегодня"
    case earlier = "Ранее"
}

struct AppNotification: Identifiable, Decodable, Equatable, Sendable, Hashable {
    let id: String
    let category: NotificationCategory
    /// Optional backend hint: `graduationcap`, `bubble`, `alarm`, `gear`, …
    let iconType: String?
    let title: String
    let content: String
    /// ISO 8601, e.g. `2026-05-14T12:34:56Z`
    let createdAt: String
    let isRead: Bool

    func withRead(_ read: Bool) -> AppNotification {
        AppNotification(id: id, category: category, iconType: iconType, title: title, content: content, createdAt: createdAt, isRead: read)
    }
}

// MARK: - API envelopes

enum NotificationDateParsing {
    private static let withFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let plain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func parse(_ raw: String) -> Date? {
        if let d = Self.withFractional.date(from: raw) { return d }
        return Self.plain.date(from: raw)
    }
}

enum NotificationRelativeTime {
    private static let timeOnly: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "HH:mm"
        return f
    }()

    private static let dayMonth: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.setLocalizedDateFormatFromTemplate("dMMM")
        return f
    }()

    static func label(for date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let startOfNow = calendar.startOfDay(for: now)
        let startOfDate = calendar.startOfDay(for: date)

        if startOfDate == startOfNow {
            let minutes = Int(now.timeIntervalSince(date) / 60)
            if minutes >= 0, minutes < 60 {
                if minutes < 1 { return "только что" }
                return "\(minutes) мин. назад"
            }
            return Self.timeOnly.string(from: date)
        }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: startOfNow), startOfDate == yesterday {
            return "Вчера"
        }

        let y1 = calendar.component(.year, from: date)
        let y2 = calendar.component(.year, from: now)
        if y1 == y2 {
            return Self.dayMonth.string(from: date)
        }

        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.setLocalizedDateFormatFromTemplate("dMMM yyyy")
        return f.string(from: date)
    }
}

enum NotificationGrouping {
    static func bucket(for date: Date, now: Date = Date(), calendar: Calendar = .current) -> NotificationTimeBucket {
        let startOfNow = calendar.startOfDay(for: now)
        let startOfDate = calendar.startOfDay(for: date)
        return startOfDate == startOfNow ? .today : .earlier
    }

    static func sections(from items: [AppNotification], now: Date = Date()) -> [(NotificationTimeBucket, [AppNotification])] {
        let parsed: [(AppNotification, Date)] = items.compactMap { n in
            guard let d = NotificationDateParsing.parse(n.createdAt) else { return nil }
            return (n, d)
        }
        .sorted { $0.1 > $1.1 }

        var today: [AppNotification] = []
        var earlier: [AppNotification] = []

        for (n, d) in parsed {
            switch NotificationGrouping.bucket(for: d, now: now) {
            case .today: today.append(n)
            case .earlier: earlier.append(n)
            }
        }

        var out: [(NotificationTimeBucket, [AppNotification])] = []
        if !today.isEmpty { out.append((.today, today)) }
        if !earlier.isEmpty { out.append((.earlier, earlier)) }
        return out
    }
}
