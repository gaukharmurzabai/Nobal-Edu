import Foundation
import UIKit

struct ProfileUpdateRequest: Encodable, Sendable {
    let groupType: String?
    let courseYear: Int?
    let gpa: Double?
    let ieltsPassed: Bool?
    let ieltsScore: Double?
    let satPassed: Bool?
    let satScore: Int?
    let targetCountry: String?
    let targetMajor: String?
    let notes: String?
}

struct UserMeUpdateRequest: Encodable, Sendable {
    let fullName: String?
}

struct ProfileOutData: Decodable, Sendable {
    let id: String
    let groupType: String?
    let courseYear: Int?
    let gpa: Double?
    let targetCountry: String?
    let targetMajor: String?
    let notes: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        groupType = try c.decodeIfPresent(String.self, forKey: .groupType)
        courseYear = try c.decodeIfPresent(Int.self, forKey: .courseYear)
        gpa = try c.decodeIfPresent(Double.self, forKey: .gpa)
        targetCountry = try c.decodeIfPresent(String.self, forKey: .targetCountry)
        targetMajor = try c.decodeIfPresent(String.self, forKey: .targetMajor)
        notes = try c.decodeIfPresent(String.self, forKey: .notes)
    }

    private enum CodingKeys: String, CodingKey {
        case id, groupType, courseYear, gpa, targetCountry, targetMajor, notes
    }
}

struct ProfileResponseEnvelope: Decodable, Sendable {
    let success: Bool?
    let data: ProfileOutData?
}

final class ProfileAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func updateStudentProfile(
        accessToken: String,
        studentId: String,
        body: ProfileUpdateRequest
    ) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "PUT",
            path: BackendV1Paths.Students.profile(studentId: studentId),
            body: body,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }

    func fetchStudentProfile(accessToken: String, studentId: String) async throws -> ProfileOutData {
        let resp: ProfileResponseEnvelope = try await client.request(
            "GET",
            path: BackendV1Paths.Students.profile(studentId: studentId),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard let data = resp.data else {
            throw APIError.server(statusCode: 200, payload: nil, body: nil)
        }
        return data
    }

    func updateUserMe(accessToken: String, fullName: String) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "PUT",
            path: BackendV1Paths.Users.me,
            body: UserMeUpdateRequest(fullName: fullName),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }

    /// Tries server upload; falls back to local cache when endpoint is unavailable.
    func uploadAvatar(
        accessToken: String,
        userId: String,
        imageData: Data,
        fileName: String = "avatar.jpg"
    ) async throws {
        do {
            let resp: UserMeResponse = try await client.uploadMultipart(
                path: BackendV1Paths.Users.avatar,
                fileData: imageData,
                fileName: fileName,
                mimeType: "image/jpeg",
                fileFieldName: "file",
                headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
            )
            if resp.data != nil { return }
        } catch let error as APIError {
            if case .server(let code, _, _) = error, code == 404 || code == 405 || code == 501 {
                if let image = UIImage(data: imageData) {
                    ProfileAvatarStore.shared.save(image, userId: userId)
                }
                return
            }
            throw error
        }

        if let image = UIImage(data: imageData) {
            ProfileAvatarStore.shared.save(image, userId: userId)
        }
    }
}
