import SwiftUI

struct SuccessAdmissionStory: Identifiable, Equatable {
    let id: String
    let name: String
    /// Bundled avatar (`Resources/`).
    let avatarResource: String
    let storyImageResource: String
    let bodyText: String
    let hoursAgo: Int
    let photoUrl: String?

    static let curated: [SuccessAdmissionStory] = [
        SuccessAdmissionStory(
            id: "birkanym",
            name: "Бирганым",
            avatarResource: "Алия",
            storyImageResource: "Rectangle 59",
            bodyText: "Я поступила в MBZUAI. Самостоятельно подготовилась к поступлению, собрала сильное портфолио и получила полный грант на бакалавриат по искусственному интеллекту.",
            hoursAgo: 3,
            photoUrl: nil
        ),
        SuccessAdmissionStory(
            id: "akzhan",
            name: "Акжан",
            avatarResource: "Бауыржан",
            storyImageResource: "Rectangle 59 (1)",
            bodyText: "Я поступил в KBTU. Сфокусировался на математике и английском, подал документы вовремя и получил место на направлении «Компьютерные науки».",
            hoursAgo: 5,
            photoUrl: nil
        ),
        SuccessAdmissionStory(
            id: "zhansaya",
            name: "Жансая",
            avatarResource: "Border",
            storyImageResource: "Rectangle 59 (2)",
            bodyText: "Я поступила в CUHK. Усердно готовилась к IELTS и эссе, благодаря чему поступила в CUHK со стипендией на программу бизнес-аналитики.",
            hoursAgo: 8,
            photoUrl: nil
        ),
        SuccessAdmissionStory(
            id: "arman",
            name: "Арман",
            avatarResource: "Арман",
            storyImageResource: "Rectangle 59 (3)",
            bodyText: "Я поступил в SDU. Самостоятельно подготовился к поступлению, выиграл грант и уже на первом курсе начал участвовать в хакатонах.",
            hoursAgo: 12,
            photoUrl: nil
        ),
        SuccessAdmissionStory(
            id: "madina",
            name: "Мадина",
            avatarResource: "Мадина",
            storyImageResource: "Rectangle 59 (4)",
            bodyText: "Я поступила в HKBU. С детства мечтала учиться за рубежом, сама подготовила документы и успешно поступила на направление «Медиа и коммуникации».",
            hoursAgo: 18,
            photoUrl: nil
        ),
    ]

    var storyHeadline: String {
        guard let dot = bodyText.range(of: ". ") else { return bodyText }
        return String(bodyText[..<dot.upperBound])
    }

    var storyDetail: String {
        guard let dot = bodyText.range(of: ". ") else { return "" }
        return String(bodyText[dot.upperBound...]).trimmingCharacters(in: .whitespaces)
    }

    /// API (`AlumniOut`) + bundled avatar fallback.
    static func merged(with apiStories: [MainAlumniStory]) -> [SuccessAdmissionStory] {
        guard !apiStories.isEmpty else { return curated }
        return apiStories.enumerated().map { index, api in
            let template = curated[min(index, curated.count - 1)]
            let text = api.storyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? template.bodyText
                : api.storyText
            return SuccessAdmissionStory(
                id: api.id,
                name: api.studentName,
                avatarResource: template.avatarResource,
                storyImageResource: template.storyImageResource,
                bodyText: text,
                hoursAgo: hoursAgo(from: api.createdAt) ?? template.hoursAgo,
                photoUrl: api.photoUrl
            )
        }
    }

    private static func hoursAgo(from iso: String?) -> Int? {
        guard let iso,
              let date = CalendarEventDateParser.parse(iso) else { return nil }
        let hours = Int(Date().timeIntervalSince(date) / 3600)
        return max(1, hours)
    }
}

enum SuccessAdmissionStyle {
    static let storyRing = LinearGradient(
        colors: [
            Color(red: 0.18, green: 0.78, blue: 0.72),
            Color(red: 0.98, green: 0.82, blue: 0.28),
        ],
        startPoint: .bottomLeading,
        endPoint: .topTrailing
    )
}
