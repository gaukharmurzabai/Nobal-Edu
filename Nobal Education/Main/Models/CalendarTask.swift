import Foundation
import SwiftData

enum CalendarTaskKind: String, CaseIterable, Codable {
    case deadline
    case assignment

    var title: String {
        switch self {
        case .deadline: "Дедлайн"
        case .assignment: "Задание"
        }
    }

    var icon: String {
        switch self {
        case .deadline: "alarm"
        case .assignment: "checkmark.circle"
        }
    }
}

enum CalendarTaskImportance: String, CaseIterable, Codable {
    case high
    case medium

    var title: String {
        switch self {
        case .high: "Высокая"
        case .medium: "Средняя"
        }
    }

    var dotColorName: String {
        switch self {
        case .high: "red"
        case .medium: "yellow"
        }
    }
}

@Model
final class CalendarTask {
    var title: String
    var kindRaw: String
    var importanceRaw: String
    var reminderEnabled: Bool
    var reminderMinutesBefore: Int
    /// Начало календарного дня (локально).
    var scheduledDay: Date
    var startTime: Date
    var endTime: Date
    var location: String
    var notes: String
    var isCompleted: Bool
    var createdAt: Date

    init(
        title: String,
        kind: CalendarTaskKind,
        importance: CalendarTaskImportance,
        reminderEnabled: Bool,
        reminderMinutesBefore: Int,
        scheduledDay: Date,
        startTime: Date,
        endTime: Date,
        location: String = "",
        notes: String = "",
        isCompleted: Bool = false,
        createdAt: Date = .now
    ) {
        self.title = title
        self.kindRaw = kind.rawValue
        self.importanceRaw = importance.rawValue
        self.reminderEnabled = reminderEnabled
        self.reminderMinutesBefore = reminderMinutesBefore
        self.scheduledDay = scheduledDay
        self.startTime = startTime
        self.endTime = endTime
        self.location = location
        self.notes = notes
        self.isCompleted = isCompleted
        self.createdAt = createdAt
    }

    var kind: CalendarTaskKind {
        get { CalendarTaskKind(rawValue: kindRaw) ?? .assignment }
        set { kindRaw = newValue.rawValue }
    }

    var importance: CalendarTaskImportance {
        get { CalendarTaskImportance(rawValue: importanceRaw) ?? .medium }
        set { importanceRaw = newValue.rawValue }
    }
}
