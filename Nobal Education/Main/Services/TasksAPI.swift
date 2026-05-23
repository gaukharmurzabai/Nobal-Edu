import Foundation

struct TaskOut: Decodable, Sendable, Identifiable {
    let id: String
    let title: String
    let status: String?
    /// Backend field is `deadline`; exposed as dueDate for UI.
    let dueDate: String?
    let description: String?
    let priority: String?
    let location: String?
    let reminderEnabled: Bool?
    let reminderMinutesBefore: Int?
    let taskType: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        title = try c.decode(String.self, forKey: .title)
        status = try c.decodeIfPresent(String.self, forKey: .status)
        dueDate =
            try c.decodeIfPresent(String.self, forKey: .dueDate)
            ?? c.decodeIfPresent(String.self, forKey: .deadline)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        priority = try c.decodeIfPresent(String.self, forKey: .priority)
        location = try c.decodeIfPresent(String.self, forKey: .location)
        reminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .reminderEnabled)
        reminderMinutesBefore = try c.decodeIfPresent(Int.self, forKey: .reminderMinutesBefore)
        taskType = try c.decodeIfPresent(String.self, forKey: .taskType)
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, status, dueDate, deadline, description, priority, location
        case reminderEnabled, reminderMinutesBefore, taskType
    }
}

struct PaginatedTasksResponse: Decodable, Sendable {
    let success: Bool?
    let data: [TaskOut]
    let meta: PaginatedMeta?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        success = try c.decodeIfPresent(Bool.self, forKey: .success)
        data = try c.decodeIfPresent([TaskOut].self, forKey: .data) ?? []
        meta = try c.decodeIfPresent(PaginatedMeta.self, forKey: .meta)
    }

    private enum CodingKeys: String, CodingKey {
        case success, data, meta
    }
}

struct TaskCreateBody: Encodable, Sendable {
    let title: String
    let description: String?
    let deadline: String?
    let priority: String?
    let reminderEnabled: Bool?
    let reminderMinutesBefore: Int?
    let location: String?
    let taskType: String?

    enum CodingKeys: String, CodingKey {
        case title, description, deadline, priority, location, reminderEnabled, reminderMinutesBefore, taskType
    }
}

struct TaskStatusBody: Encodable, Sendable {
    let status: String
}

final class TasksAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func listStudentTasks(
        accessToken: String,
        studentId: String,
        page: Int = 1,
        pageSize: Int = 50
    ) async throws -> PaginatedTasksResponse {
        try await client.request(
            "GET",
            path: BackendV1Paths.Students.tasks(studentId: studentId),
            queryItems: [
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "page_size", value: "\(pageSize)"),
            ],
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func createPersonal(accessToken: String, body: TaskCreateBody) async throws -> APIEnvelope<TaskOut> {
        try await client.request(
            "POST",
            path: BackendV1Paths.Tasks.personal,
            body: body,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func updateStatus(accessToken: String, taskId: String, status: String) async throws -> APIEnvelope<TaskOut> {
        try await client.request(
            "PATCH",
            path: BackendV1Paths.Tasks.status(id: taskId),
            body: TaskStatusBody(status: status),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }
}
