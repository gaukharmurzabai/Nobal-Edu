import Foundation

final class ConsultantAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func fetchAssignedConductor(accessToken: String) async throws -> MainUserProfile {
        let resp: UserMeResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Users.conductor,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard let user = resp.data else { throw MainDashboardAPIError.missingData }
        return user
    }
}
