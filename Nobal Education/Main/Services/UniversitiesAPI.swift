import Foundation

final class UniversitiesAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func list(
        accessToken: String,
        page: Int = 1,
        pageSize: Int = 20,
        country: String? = nil,
        search: String? = nil
    ) async throws -> PaginatedUniversitiesResponse {
        var query: [URLQueryItem] = [
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "page_size", value: "\(pageSize)"),
        ]
        if let country { query.append(URLQueryItem(name: "country", value: country)) }
        if let search { query.append(URLQueryItem(name: "search", value: search)) }

        return try await client.request(
            "GET",
            path: BackendV1Paths.Universities.list,
            queryItems: query,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func detail(accessToken: String, universityId: String) async throws -> UniversityDetailResponse {
        try await client.request(
            "GET",
            path: BackendV1Paths.Universities.detail(id: universityId),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }
}

struct UniversityDetailResponse: Decodable, Sendable {
    let success: Bool?
    let data: UniversityDetailData?
}

struct UniversityDetailData: Decodable, Sendable {
    let university: MainUniversityItem
    let programs: [UniversityProgramOut]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        university = try c.decode(MainUniversityItem.self, forKey: .university)
        programs = try c.decodeIfPresent([UniversityProgramOut].self, forKey: .programs) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case university, programs
    }
}

struct UniversityProgramOut: Decodable, Sendable, Identifiable, Equatable {
    let id: String
    let name: String
    let degreeLevel: String?
    let field: String?
    let minIelts: Double?
    let minSat: Int?
    let scholarshipInfo: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeProgramId(forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        degreeLevel = try c.decodeIfPresent(String.self, forKey: .degreeLevel)
        field = try c.decodeIfPresent(String.self, forKey: .field)
        minIelts = try c.decodeIfPresent(Double.self, forKey: .minIelts)
        minSat = try c.decodeIfPresent(Int.self, forKey: .minSat)
        scholarshipInfo = try c.decodeIfPresent(String.self, forKey: .scholarshipInfo)
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, field, degreeLevel, minIelts, minSat, scholarshipInfo
    }

    var displayTitle: String {
        let level = degreeLevel.flatMap(Self.degreeLabel(for:))
        if let level { return "\(name) · \(level)" }
        return name
    }

    private static func degreeLabel(for raw: String) -> String? {
        switch raw.lowercased() {
        case "bachelor": return "Бакалавриат"
        case "master": return "Магистратура"
        case "phd": return "Докторантура"
        case "foundation": return "Подготовительная программа"
        default: return raw.capitalized
        }
    }
}

private extension KeyedDecodingContainer {
    func decodeProgramId(forKey key: Key) throws -> String {
        if let s = try? decode(String.self, forKey: key) { return s }
        let uuid = try decode(UUID.self, forKey: key)
        return uuid.uuidString
    }
}
