import Foundation

// MARK: - User

struct MainUserProfile: Decodable, Sendable, Equatable {
    let id: String
    let email: String
    let fullName: String
    let role: String
    let isActive: Bool
    let avatarUrl: String?
    let createdAt: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        email = try c.decode(String.self, forKey: .email)
        fullName = try c.decodeIfPresent(String.self, forKey: .fullName) ?? ""
        role = try c.decodeIfPresent(String.self, forKey: .role) ?? "student"
        isActive = try c.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        avatarUrl = try c.decodeIfPresent(String.self, forKey: .avatarUrl)
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
    }

    private enum CodingKeys: String, CodingKey {
        case id, email, fullName, role, isActive, avatarUrl, createdAt
    }
}

struct UserMeResponse: Decodable, Sendable {
    let success: Bool?
    let data: MainUserProfile?
}

// MARK: - Alumni

struct MainAlumniStory: Decodable, Sendable, Identifiable, Equatable {
    let id: String
    let studentName: String
    let universityName: String?
    let programName: String?
    let storyText: String
    let photoUrl: String?
    let createdAt: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeUUIDString(forKey: .id)
        studentName = try c.decode(String.self, forKey: .studentName)
        universityName = try c.decodeIfPresent(String.self, forKey: .universityName)
        programName = try c.decodeIfPresent(String.self, forKey: .programName)
        storyText = try c.decode(String.self, forKey: .storyText)
        photoUrl = try c.decodeIfPresent(String.self, forKey: .photoUrl)
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
    }

    private enum CodingKeys: String, CodingKey {
        case id, studentName, universityName, programName, storyText, photoUrl, createdAt
    }
}

struct AlumniListResponse: Decodable, Sendable {
    let success: Bool?
    let data: [MainAlumniStory]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        success = try c.decodeIfPresent(Bool.self, forKey: .success)
        data = try c.decodeIfPresent([MainAlumniStory].self, forKey: .data) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case success, data
    }
}

// MARK: - FAQ

struct MainFAQItem: Decodable, Sendable, Identifiable, Equatable {
    let id: String
    let question: String
    let answer: String

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        question = try c.decode(String.self, forKey: .question)
        answer = try c.decode(String.self, forKey: .answer)
    }

    private enum CodingKeys: String, CodingKey {
        case id, question, answer
    }
}

struct FAQListResponse: Decodable, Sendable {
    let success: Bool?
    let data: [MainFAQItem]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        success = try c.decodeIfPresent(Bool.self, forKey: .success)
        data = try c.decodeIfPresent([MainFAQItem].self, forKey: .data) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case success, data
    }
}

// MARK: - Universities (paginated)

struct MainUniversityItem: Decodable, Sendable, Identifiable, Equatable {
    let id: String
    let name: String
    let country: String
    let city: String?
    let description: String?
    let acceptanceRate: Double?
    let logoUrl: String?
    let coverImageUrl: String?
    let qsRanking: Int?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeUUIDString(forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        country = try c.decode(String.self, forKey: .country)
        city = try c.decodeIfPresent(String.self, forKey: .city)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        acceptanceRate = try c.decodeIfPresent(Double.self, forKey: .acceptanceRate)
        logoUrl = try c.decodeIfPresent(String.self, forKey: .logoUrl)
        coverImageUrl = try c.decodeIfPresent(String.self, forKey: .coverImageUrl)
        qsRanking = try c.decodeIfPresent(Int.self, forKey: .qsRanking)
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, country, city, description, acceptanceRate, logoUrl, coverImageUrl, qsRanking
    }
}

private extension KeyedDecodingContainer {
    func decodeUUIDString(forKey key: Key) throws -> String {
        if let s = try? decode(String.self, forKey: key) { return s }
        let uuid = try decode(UUID.self, forKey: key)
        return uuid.uuidString
    }
}

struct PaginatedMeta: Decodable, Sendable {
    let page: Int
    let pageSize: Int
    let total: Int

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        page = try c.decode(Int.self, forKey: .page)
        pageSize = try c.decode(Int.self, forKey: .pageSize)
        total = try c.decode(Int.self, forKey: .total)
    }

    private enum CodingKeys: String, CodingKey {
        case page, pageSize, total
    }
}

struct PaginatedUniversitiesResponse: Decodable, Sendable {
    let success: Bool?
    let data: [MainUniversityItem]
    let meta: PaginatedMeta?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        success = try c.decodeIfPresent(Bool.self, forKey: .success)
        data = try c.decodeIfPresent([MainUniversityItem].self, forKey: .data) ?? []
        meta = try c.decodeIfPresent(PaginatedMeta.self, forKey: .meta)
    }

    private enum CodingKeys: String, CodingKey {
        case success, data, meta
    }
}

// MARK: - Calendar

struct MainCalendarEvent: Decodable, Sendable, Identifiable, Equatable {
    let id: String
    let title: String
    let description: String?
    let eventType: String
    let startTime: String
    let endTime: String?
    let allDay: Bool
    let color: String

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        eventType = try c.decode(String.self, forKey: .eventType)
        startTime = try c.decode(String.self, forKey: .startTime)
        endTime = try c.decodeIfPresent(String.self, forKey: .endTime)
        allDay = try c.decode(Bool.self, forKey: .allDay)
        color = try c.decode(String.self, forKey: .color)
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, description, eventType, startTime, endTime, allDay, color
    }
}

struct CalendarEventsResponse: Decodable, Sendable {
    let success: Bool?
    let data: [MainCalendarEvent]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        success = try c.decodeIfPresent(Bool.self, forKey: .success)
        data = try c.decodeIfPresent([MainCalendarEvent].self, forKey: .data) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case success, data
    }
}

enum MainDashboardAPIError: Error, LocalizedError {
    case missingData

    var errorDescription: String? {
        switch self {
        case .missingData:
            return "Сервер вернул пустой ответ."
        }
    }
}
