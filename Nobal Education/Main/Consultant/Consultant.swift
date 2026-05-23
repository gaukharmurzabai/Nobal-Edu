import Foundation
import SwiftUI

struct ConsultantSkill: Identifiable, Hashable {
    let id = UUID()
    let icon: String
    let title: String
}

struct Consultant: Identifiable, Hashable {
    let id: UUID
    /// Backend user id when loaded from API.
    let apiUserId: String?
    let name: String
    let title: String
    let imageResource: String
    let remoteAvatarUrl: String?
    let rating: Double
    let reviewCount: Int
    let levelTag: String
    let nextSlotLabel: String
    let biography: String
    let skills: [ConsultantSkill]
    let admittedLabel: String
    let grantsLabel: String

    static let nazken = Consultant(
        id: UUID(uuidString: "A1B2C3D4-E5F6-7890-ABCD-EF1234567890")!,
        apiUserId: nil,
        name: "Назкен Бекхалиева",
        title: "Эксперт по образованию",
        imageResource: "Mentor",
        remoteAvatarUrl: nil,
        rating: 4.9,
        reviewCount: 124,
        levelTag: "Ведущий",
        nextSlotLabel: "Ближайшее окно: завтра, 10:00",
        biography: """
        Более 8 лет помогаю студентам поступать в ведущие университеты мира. \
        Разрабатываю индивидуальную стратегию подачи, сопровождаю эссе и готовлю к интервью.
        """,
        skills: [
            ConsultantSkill(icon: "graduationcap.fill", title: "Поступление в Ivy League"),
            ConsultantSkill(icon: "dollarsign.circle.fill", title: "Стратегия стипендий"),
            ConsultantSkill(icon: "doc.text.fill", title: "Редактирование эссе"),
        ],
        admittedLabel: "450+",
        grantsLabel: "$12M"
    )

    static func fromAPI(_ user: MainUserProfile) -> Consultant {
        let stableId = UUID(uuidString: user.id) ?? nazken.id
        let name = user.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        return Consultant(
            id: stableId,
            apiUserId: user.id,
            name: name.isEmpty ? nazken.name : name,
            title: "Эксперт по образованию",
            imageResource: "Mentor",
            remoteAvatarUrl: user.avatarUrl,
            rating: nazken.rating,
            reviewCount: nazken.reviewCount,
            levelTag: nazken.levelTag,
            nextSlotLabel: nazken.nextSlotLabel,
            biography: nazken.biography,
            skills: nazken.skills,
            admittedLabel: nazken.admittedLabel,
            grantsLabel: nazken.grantsLabel
        )
    }
}

// MARK: - Portrait

struct ConsultantPortrait: View {
    let consultant: Consultant
    var contentMode: ContentMode = .fill

    var body: some View {
        RemoteOrBundledImage(
            remoteURLString: consultant.remoteAvatarUrl,
            bundledName: consultant.imageResource,
            contentMode: contentMode
        )
    }
}

struct ChatMessage: Identifiable, Equatable {
    let id: String
    let text: String
    let isOutgoing: Bool
    let time: String
    /// Разделитель дня («Вчера», «Сегодня») — показывается перед сообщением.
    let daySeparator: String?

    init(
        id: String = UUID().uuidString,
        text: String,
        isOutgoing: Bool,
        time: String,
        daySeparator: String?
    ) {
        self.id = id
        self.text = text
        self.isOutgoing = isOutgoing
        self.time = time
        self.daySeparator = daySeparator
    }
}

enum ConsultationFormat: String, CaseIterable, Identifiable {
    case video
    case audio
    case chat

    var id: String { rawValue }

    var title: String {
        switch self {
        case .video: "Видеозвонок"
        case .audio: "Аудиозвонок"
        case .chat: "Чат-сессия"
        }
    }

    var icon: String {
        switch self {
        case .video: "video.fill"
        case .audio: "phone.fill"
        case .chat: "message.fill"
        }
    }
}
