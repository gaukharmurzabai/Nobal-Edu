import Foundation
import UniformTypeIdentifiers

struct StudentDocumentOut: Decodable, Sendable, Identifiable {
    let id: String
    let docType: String
    let url: String
    let contentType: String
    let size: Int
    let createdAt: String

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        docType = try c.decode(String.self, forKey: .docType)
        url = try c.decode(String.self, forKey: .url)
        contentType = try c.decode(String.self, forKey: .contentType)
        size = try c.decode(Int.self, forKey: .size)
        createdAt = try c.decode(String.self, forKey: .createdAt)
    }

    private enum CodingKeys: String, CodingKey {
        case id, docType, url, contentType, size, createdAt
    }

    var displayName: String {
        docTypeLabel + fileExtension
    }

    var docTypeLabel: String {
        switch docType {
        case "cv": return "Резюме"
        case "motivation_letter": return "Мотивационное письмо"
        case "recommendation_letter": return "Рекомендация"
        case "personal_statement": return "Личное заявление"
        default: return "Документ"
        }
    }

    private var fileExtension: String {
        if contentType.contains("pdf") { return ".pdf" }
        if contentType.contains("jpeg") || contentType.contains("jpg") { return ".jpg" }
        if contentType.contains("png") { return ".png" }
        return ""
    }
}

struct DocumentsListResponse: Decodable, Sendable {
    let success: Bool?
    let data: [StudentDocumentOut]
}

struct DocumentUploadResult: Decodable, Sendable {
    let id: String
    let docType: String
    let url: String
}

struct DocumentUploadEnvelope: Decodable, Sendable {
    let success: Bool?
    let data: DocumentUploadResult?
}

enum DocumentTypeOption: String, CaseIterable, Identifiable {
    case cv
    case motivationLetter = "motivation_letter"
    case recommendationLetter = "recommendation_letter"
    case personalStatement = "personal_statement"
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cv: return "Резюме"
        case .motivationLetter: return "Мотивационное письмо"
        case .recommendationLetter: return "Рекомендация"
        case .personalStatement: return "Личное заявление"
        case .other: return "Другое"
        }
    }
}

final class DocumentsAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func list(accessToken: String, studentId: String) async throws -> [StudentDocumentOut] {
        let resp: DocumentsListResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Students.documents(studentId: studentId),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data
    }

    func upload(
        accessToken: String,
        studentId: String,
        fileData: Data,
        fileName: String,
        mimeType: String,
        docType: String
    ) async throws -> DocumentUploadResult {
        let resp: DocumentUploadEnvelope = try await client.uploadMultipart(
            path: BackendV1Paths.Students.documents(studentId: studentId),
            queryItems: [URLQueryItem(name: "doc_type", value: docType)],
            fileData: fileData,
            fileName: fileName,
            mimeType: mimeType,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success != false, let data = resp.data else {
            throw APIError.server(statusCode: 200, payload: nil, body: nil)
        }
        return data
    }

    func delete(accessToken: String, studentId: String, docType: String) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "DELETE",
            path: BackendV1Paths.Students.document(studentId: studentId, docType: docType),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success != false else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }
}
