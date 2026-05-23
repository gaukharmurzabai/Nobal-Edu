import Foundation

/// Russian UI copy for Navigator + Calendar (design mockups).
enum NavigatorCopy {
    static let myRoadmap = "Мой роудмап"
    static let myPath = "Мой путь"
    static let pathProgress = "ПРОГРЕСС ПУТИ"
    static let analytics = "Аналитика"
    static let admissionStages = "Этапы поступления"
    static let achievements = "Достижения"
    static let selectUniversity = "Выбрать"
    static let selectUniversityCatalog = "Выбрать университет"
    static let aboutUniversity = "Об университете"
    static let forStudents = "Для студентов"
    static let faculties = "Факультеты"
    static let additional = "Дополнительно"
    static let programs = "Программы"
    static let admissionSuccess = "Успешное поступление"
    static let popularity = "Популярность"
    static let catalogTitle = "Каталог ВУЗов"
    static let catalogSubtitle = "Определитесь с направлением, чтобы открыть персональный путь поступления"
    static let viewDetails = "Подробнее"
    static let openRoadmap = "Открыть роудмап"
    static let browseUniversities = "Перейти к выбору вузов"
    static let pathEmptyTitle = "Путь ещё не начат"
    static let pathEmptySubtitle = "Сначала выберите университеты, к которым хотите готовиться, чтобы мы построили ваш роудмап."
    static let pathPageSubtitle = "Персонализированный план поступления"
    static let pathActiveSubtitle = "Персональный роудмап поступления"
    static let pathSectionSubtitle = "Персонализированный план поступления"
    static let stagesPreviewTitle = "ПРЕДПРОСМОТР ЭТАПОВ"
    static let universitiesPickerTitle = "Ваши вузы"
    static let universitiesPickerEmpty = "Загружаем каталог…"
    static let universitiesPickerHint = "Выберите вуз, чтобы открыть роудмап"
    static let roadmapEmptyTitle = "Роудмап ещё не назначен"
    static let roadmapEmptySubtitle = "Нажмите кнопку ниже — мы назначим план поступления на сервере для выбранного вуза."
    static let roadmapNoStagesSubtitle = "На сервере нет этапов для роудмапа. Запустите seed на сервере или обновите позже."
    static let assignRoadmap = "Назначить роудмап"
    static let assigningRoadmap = "Назначаем роудмап…"

    static func badgeCompleted() -> String { "ЗАВЕРШЕНО" }
    static func badgeInReview() -> String { "НА ПРОВЕРКЕ" }
    static func badgeInProgress() -> String { "В ПРОЦЕССЕ" }
    static func badgeUpcoming() -> String { "ВПЕРЕДИ" }
}

enum CalendarCopy {
    static let urgentToday = "Срочно сегодня"
    static let monthlyOverview = "Обзор за месяц"
    static let studyHours = "часов учебы"
    static let tasksSubmitted = "задач сдано"
    static let exams = "экзамена"
    static let reminders = "Напоминания"
    static let upcomingDeadlines = "Ближайшие дедлайны"
    static let prepTips = "Советы по подготовке"
    static let reminderOk = "Ок"
    static let reminderDetails = "Детали"
    static func urgentProgress(done: Int, total: Int) -> String {
        "\(done)/\(total) выполнено"
    }
    static func reminderMinutes(_ n: Int) -> String { "\(n) мин до" }
}
