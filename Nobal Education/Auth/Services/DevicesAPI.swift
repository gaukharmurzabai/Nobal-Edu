import Foundation

struct RegisterDeviceRequest: Encodable, Sendable {
    let tokenHex: String
    let platform: String
}

struct DeviceRegistrationOut: Decodable, Sendable {
    let id: String
    let platform: String
}

final class DevicesAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func register(accessToken: String, tokenHex: String, platform: String = "ios") async throws {
        let _: APIEnvelope<DeviceRegistrationOut> = try await client.request(
            "POST",
            path: BackendV1Paths.Devices.register,
            body: RegisterDeviceRequest(tokenHex: tokenHex, platform: platform),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }
}
