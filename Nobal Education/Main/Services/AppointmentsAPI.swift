import Foundation

struct AppointmentOut: Decodable, Sendable, Identifiable {
    let id: String
    let slotId: String?
    let status: String?
    let notes: String?
    let createdAt: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        if let uuid = try? c.decode(UUID.self, forKey: .slotId) {
            slotId = uuid.uuidString
        } else {
            slotId = try c.decodeIfPresent(String.self, forKey: .slotId)
        }
        status = try c.decodeIfPresent(String.self, forKey: .status)
        notes = try c.decodeIfPresent(String.self, forKey: .notes)
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
    }

    private enum CodingKeys: String, CodingKey {
        case id, slotId, status, notes, createdAt
    }
}

struct SlotOut: Decodable, Sendable, Identifiable {
    let id: String
    let startTime: String
    let endTime: String
    let durationMin: Int
    let isAvailable: Bool

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        startTime = try c.decode(String.self, forKey: .startTime)
        endTime = try c.decode(String.self, forKey: .endTime)
        durationMin = try c.decode(Int.self, forKey: .durationMin)
        isAvailable = try c.decode(Bool.self, forKey: .isAvailable)
    }

    private enum CodingKeys: String, CodingKey {
        case id, startTime, endTime, durationMin, isAvailable
    }
}

struct AppointmentsListResponse: Decodable, Sendable {
    let success: Bool?
    let data: [AppointmentOut]
}

struct SlotsListResponse: Decodable, Sendable {
    let success: Bool?
    let data: [SlotOut]
}

struct BookAppointmentBody: Encodable, Sendable {
    let slotId: String
    let notes: String?
}

final class AppointmentsAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func myAppointments(accessToken: String) async throws -> AppointmentsListResponse {
        try await client.request(
            "GET",
            path: BackendV1Paths.Appointments.my,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func listSlots(accessToken: String, conductorId: String? = nil) async throws -> SlotsListResponse {
        var query: [URLQueryItem] = []
        if let conductorId {
            query.append(URLQueryItem(name: "conductor_id", value: conductorId))
        }
        return try await client.request(
            "GET",
            path: BackendV1Paths.Appointments.slots,
            queryItems: query,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func book(accessToken: String, body: BookAppointmentBody) async throws -> APIEnvelope<AppointmentOut> {
        try await client.request(
            "POST",
            path: BackendV1Paths.Appointments.list,
            body: body,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func cancel(accessToken: String, appointmentId: String) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "PATCH",
            path: BackendV1Paths.Appointments.cancel(id: appointmentId),
            body: EmptyJSON(),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }
}
