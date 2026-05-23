import Foundation
import SwiftUI

struct UniversityFacultyItem: Hashable, Identifiable {
    let name: String
    let icon: String
    let topRank: Int?
    var accent: FacultyAccent

    var id: String { name }

    init(name: String, icon: String, topRank: Int? = nil, accent: FacultyAccent = .blue) {
        self.name = name
        self.icon = icon
        self.topRank = topRank
        self.accent = accent
    }
}

enum FacultyAccent: String, Hashable, CaseIterable {
    case blue, green, orange, purple, pink, red

    var color: Color {
        switch self {
        case .blue: return DS.ColorToken.primaryBlue
        case .green: return NavigatorTheme.successGreen
        case .orange: return Color(red: 245 / 255, green: 158 / 255, blue: 11 / 255)
        case .purple: return Color(red: 139 / 255, green: 92 / 255, blue: 246 / 255)
        case .pink: return Color(red: 236 / 255, green: 72 / 255, blue: 153 / 255)
        case .red: return Color(red: 239 / 255, green: 68 / 255, blue: 68 / 255)
        }
    }
}

struct UniversityAdditionalItem: Hashable, Identifiable {
    let title: String
    let value: String
    let footnote: String
    let topRank: Int?

    var id: String { "\(title)-\(value)" }
}

struct UniversityStudentLifeCard: Hashable, Identifiable {
    let title: String
    let subtitle: String
    let imageName: String?

    var id: String { title }
}

struct UniversityDetailExtras: Hashable {
    let programs: [String]
    let studentLifeTitle: String
    let studentLifeCards: [UniversityStudentLifeCard]
    let faculties: [UniversityFacultyItem]
    let additional: [UniversityAdditionalItem]
    let dormitoryDetail: String?
    let activities: String?
}

extension UniversityNavigatorData {
    /// Каталог KZ / зарубеж + шаблон KBTU.
    static func detailExtras(for university: UniversityCatalogItem) -> UniversityDetailExtras {
        let template = standardDetailTemplate(for: university)
        let bundled = KazakhstanUniversitiesCatalog.extras(for: university)
            ?? AbroadUniversitiesCatalog.extras(for: university)
        guard let bundled else { return template }
        return mergeDetailExtras(primary: bundled, fallback: template)
    }

    /// Финальный набор секций: каталог → API → шаблон (все вузы одинаково по структуре).
    static func idealDetailExtras(
        for university: UniversityCatalogItem,
        apiPrograms: [UniversityProgramOut]
    ) -> UniversityDetailExtras {
        let bundled = detailExtras(for: university)
        let withAPI = UniversityDetailMapper.mergedExtras(bundled: bundled, programs: apiPrograms)
        let template = standardDetailTemplate(for: university)
        return mergeDetailExtras(primary: withAPI, fallback: template)
            .applyingSharedStudentLifeImages()
    }

    /// Базовые секции как на макете KBTU — для вузов без своего bundled-контента.
    static func standardDetailTemplate(for university: UniversityCatalogItem) -> UniversityDetailExtras {
        let topRank = university.rank > 0 && university.rank <= 100 ? university.rank : nil

        return UniversityDetailExtras(
            programs: ["Бакалавриат", "Магистратура", "Докторантура (PhD)"],
            studentLifeTitle: "Для студентов",
            studentLifeCards: defaultStudentLifeCards(),
            faculties: defaultFaculties(topRank: topRank),
            additional: defaultAdditionalItems(for: university.countryGroup),
            dormitoryDetail: nil,
            activities: nil
        )
    }

    private static func defaultStudentLifeCards() -> [UniversityStudentLifeCard] {
        [
            UniversityStudentLifeCard(
                title: "Кампус",
                subtitle: "Учебные корпуса, библиотека и студенческая инфраструктура",
                imageName: UniversityNavigatorData.studentLifeCampusImage
            ),
            UniversityStudentLifeCard(
                title: "Общежитие",
                subtitle: "Стоимость и условия — уточняйте в приёмной комиссии",
                imageName: UniversityNavigatorData.studentLifeDormitoryImage
            ),
        ]
    }

    private static func defaultFaculties(topRank: Int?) -> [UniversityFacultyItem] {
        [
            UniversityFacultyItem(name: "Бизнес и экономика", icon: "briefcase.fill", accent: .orange),
            UniversityFacultyItem(name: "Инженерия и технологии", icon: "gearshape.fill", accent: .blue),
            UniversityFacultyItem(
                name: "Естественные и гуманитарные науки",
                icon: "atom",
                topRank: topRank,
                accent: .green
            ),
            UniversityFacultyItem(name: "IT и цифровые науки", icon: "desktopcomputer", accent: .purple),
        ]
    }

    private static func defaultAdditionalItems(for country: UniversityCountryGroup) -> [UniversityAdditionalItem] {
        switch country {
        case .international:
            return [
                UniversityAdditionalItem(
                    title: "IELTS",
                    value: "Уточняйте",
                    footnote: "Academic version; минимум зависит от программы.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "SAT",
                    value: "Уточняйте",
                    footnote: "Может потребоваться для бакалавриата.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "Уточняйте",
                    footnote: "Гранты и скидки — на сайте университета.",
                    topRank: nil
                ),
            ]
        case .kazakhstan:
            return [
                UniversityAdditionalItem(
                    title: "ЕНТ",
                    value: "Уточняйте",
                    footnote: "Минимальный балл зависит от программы и конкурса.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Стипендия",
                    value: "Уточняйте",
                    footnote: "Гранты и скидки — на сайте университета.",
                    topRank: nil
                ),
                UniversityAdditionalItem(
                    title: "Цена за общежитие",
                    value: "Уточняйте",
                    footnote: "Диапазон зависит от типа комнаты и корпуса.",
                    topRank: nil
                ),
            ]
        }
    }

    static func mergeDetailExtras(
        primary: UniversityDetailExtras,
        fallback: UniversityDetailExtras
    ) -> UniversityDetailExtras {
        UniversityDetailExtras(
            programs: primary.programs.isEmpty ? fallback.programs : primary.programs,
            studentLifeTitle: primary.studentLifeTitle.isEmpty ? fallback.studentLifeTitle : primary.studentLifeTitle,
            studentLifeCards: mergedStudentLifeCards(primary: primary.studentLifeCards, fallback: fallback.studentLifeCards),
            faculties: primary.faculties.isEmpty ? fallback.faculties : primary.faculties,
            additional: mergedAdditional(primary: primary.additional, fallback: fallback.additional),
            dormitoryDetail: primary.dormitoryDetail ?? fallback.dormitoryDetail,
            activities: primary.activities ?? fallback.activities
        )
    }

    private static func mergedStudentLifeCards(
        primary: [UniversityStudentLifeCard],
        fallback: [UniversityStudentLifeCard]
    ) -> [UniversityStudentLifeCard] {
        guard !primary.isEmpty else { return fallback }
        guard primary.count < fallback.count else { return primary }
        var result = primary
        let existing = Set(primary.map(\.title))
        for card in fallback where !existing.contains(card.title) {
            result.append(card)
        }
        return result
    }

    private static func mergedAdditional(
        primary: [UniversityAdditionalItem],
        fallback: [UniversityAdditionalItem]
    ) -> [UniversityAdditionalItem] {
        guard !primary.isEmpty else { return fallback }
        var result = primary
        let existing = Set(primary.map { $0.title.uppercased() })
        for item in fallback where !existing.contains(item.title.uppercased()) {
            result.append(item)
        }
        return result
    }
}

// MARK: - Shared «Для студентов» images

extension UniversityDetailExtras {
    func applyingSharedStudentLifeImages() -> UniversityDetailExtras {
        UniversityDetailExtras(
            programs: programs,
            studentLifeTitle: studentLifeTitle,
            studentLifeCards: studentLifeCards.map { $0.applyingSharedStudentLifeImage() },
            faculties: faculties,
            additional: additional,
            dormitoryDetail: dormitoryDetail,
            activities: activities
        )
    }
}

extension UniversityStudentLifeCard {
    func applyingSharedStudentLifeImage() -> UniversityStudentLifeCard {
        let lowered = title.lowercased()
        let imageName: String?
        if lowered.contains("кампус") {
            imageName = UniversityNavigatorData.studentLifeCampusImage
        } else if lowered.contains("общежит") {
            imageName = UniversityNavigatorData.studentLifeDormitoryImage
        } else {
            imageName = self.imageName
        }
        return UniversityStudentLifeCard(title: title, subtitle: subtitle, imageName: imageName)
    }
}
