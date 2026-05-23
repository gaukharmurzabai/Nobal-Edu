import Foundation

/// Persists chosen university via profile notes + roadmap assign API.
@MainActor
final class NavigatorSelectionStore: ObservableObject {
    static let universityIdMarker = "target_university_id="
    static let universityNameMarker = "target_university_name="

    @Published private(set) var lastError: String?

    private let profileAPI = ProfileAPI()
    private let roadmapsAPI = RoadmapsAPI()

    func selectUniversity(
        _ university: UniversityCatalogItem,
        auth: AuthStore
    ) async -> Bool {
        guard let token = auth.tokens?.accessToken,
              let studentId = auth.currentUserId else {
            lastError = "Войдите в аккаунт, чтобы сохранить выбор."
            return false
        }

        lastError = nil

        do {
            let existing = try? await profileAPI.fetchStudentProfile(accessToken: token, studentId: studentId)
            let notes = Self.notesWithUniversity(
                base: existing?.notes,
                universityId: university.id,
                universityName: university.name
            )
            try await profileAPI.updateStudentProfile(
                accessToken: token,
                studentId: studentId,
                body: ProfileUpdateRequest(
                    groupType: existing?.groupType,
                    courseYear: existing?.courseYear,
                    gpa: existing?.gpa,
                    ieltsPassed: nil,
                    ieltsScore: nil,
                    satPassed: nil,
                    satScore: nil,
                    targetCountry: university.countryGroup == .kazakhstan ? "Kazakhstan" : university.location,
                    targetMajor: existing?.targetMajor,
                    notes: notes
                )
            )
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? "Не удалось сохранить профиль."
        }

        await assignRoadmapIfPossible(token: token, studentId: studentId, university: university)

        return lastError == nil
    }

    func universityId(fromProfileNotes notes: String?) -> String? {
        guard let notes else { return nil }
        return Self.parseValue(in: notes, marker: Self.universityIdMarker)
    }

    func syncFocusId(
        profileNotes: String?,
        catalog: [UniversityCatalogItem],
        currentFocusId: String
    ) -> String {
        guard let id = universityId(fromProfileNotes: profileNotes),
              catalog.contains(where: { $0.id == id }) else {
            return currentFocusId
        }
        return id
    }

    private func assignRoadmapIfPossible(
        token: String,
        studentId: String,
        university: UniversityCatalogItem
    ) async {
        do {
            _ = try await RoadmapAssignHelper.assign(
                accessToken: token,
                studentId: studentId,
                university: university,
                api: roadmapsAPI
            )
        } catch {
            let msg = (error as? LocalizedError)?.errorDescription ?? "Не удалось назначить роудмап на сервере."
            if lastError == nil {
                lastError = msg
            } else {
                lastError = "\(lastError!) \(msg)"
            }
        }
    }

    private static func notesWithUniversity(
        base: String?,
        universityId: String,
        universityName: String
    ) -> String {
        var parts: [String: String] = [:]
        if let base {
            for segment in base.split(separator: ";") {
                let s = String(segment).trimmingCharacters(in: .whitespaces)
                guard let eq = s.firstIndex(of: "=") else { continue }
                let key = String(s[..<eq])
                let value = String(s[s.index(after: eq)...])
                if key != "target_university_id", key != "target_university_name" {
                    parts[key] = value
                }
            }
        }
        parts["target_university_id"] = universityId
        parts["target_university_name"] = universityName
        return parts.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: ";")
    }

    private static func parseValue(in notes: String, marker: String) -> String? {
        for segment in notes.split(separator: ";") {
            let s = String(segment).trimmingCharacters(in: .whitespaces)
            if s.hasPrefix(marker) {
                return String(s.dropFirst(marker.count))
            }
        }
        return nil
    }
}
