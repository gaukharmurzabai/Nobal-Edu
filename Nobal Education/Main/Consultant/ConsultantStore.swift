import Foundation

/// Loads assigned conductor from `GET /api/v1/conductor`; falls back to bundled profile if API fails.
@MainActor
final class ConsultantStore: ObservableObject {
    @Published private(set) var consultant: Consultant = .nazken
    @Published private(set) var isLoading = false
    @Published private(set) var loadError: String?
    @Published private(set) var isFromAPI = false

    private let api = ConsultantAPI()

    func load(auth: AuthStore) async {
        guard let token = auth.tokens?.accessToken else {
            consultant = .nazken
            isFromAPI = false
            return
        }

        if AppConfig.isAPIBaseURLPlaceholder {
            consultant = .nazken
            loadError = "API_BASE_URL не настроен."
            isFromAPI = false
            return
        }

        isLoading = true
        loadError = nil
        defer { isLoading = false }

        do {
            let user = try await api.fetchAssignedConductor(accessToken: token)
            consultant = Consultant.fromAPI(user)
            isFromAPI = true
        } catch {
            consultant = .nazken
            isFromAPI = false
            loadError = (error as? LocalizedError)?.errorDescription
        }
    }
}
