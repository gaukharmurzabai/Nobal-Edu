import Foundation

/// Optional aggregate endpoint; client falls back to local computation when unavailable.
struct StudentDashboardSnapshot: Decodable, Sendable, Equatable {
    let studyHours: Int?
    let tasksDone: Int?
    let examsCount: Int?
    let urgentCompleted: Int?
    let urgentTotal: Int?
    let prepTipTitle: String?
    let prepTipBody: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        studyHours = try c.decodeIfPresent(Int.self, forKey: .studyHours)
        tasksDone = try c.decodeIfPresent(Int.self, forKey: .tasksDone)
        examsCount = try c.decodeIfPresent(Int.self, forKey: .examsCount)
        urgentCompleted = try c.decodeIfPresent(Int.self, forKey: .urgentCompleted)
        urgentTotal = try c.decodeIfPresent(Int.self, forKey: .urgentTotal)
        prepTipTitle = try c.decodeIfPresent(String.self, forKey: .prepTipTitle)
        prepTipBody = try c.decodeIfPresent(String.self, forKey: .prepTipBody)
    }

    private enum CodingKeys: String, CodingKey {
        case studyHours, tasksDone, examsCount, urgentCompleted, urgentTotal, prepTipTitle, prepTipBody
    }
}

struct StudentDashboardResponse: Decodable, Sendable {
    let success: Bool?
    let data: StudentDashboardSnapshot?
}

final class StudentDashboardAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func fetch(accessToken: String, studentId: String) async throws -> StudentDashboardSnapshot {
        let resp: StudentDashboardResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Students.dashboard(studentId: studentId),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard let data = resp.data else { throw MainDashboardAPIError.missingData }
        return data
    }
}
