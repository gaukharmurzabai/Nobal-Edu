import Foundation
import SwiftData

/// Поступление прогрессі: API endpoint жоқ — сәтті есептегеннен кейін cache.
@Model
final class CachedAdmissionProgress {
    var updatedAt: Date
    var percent: Int
    var stepCurrent: Int
    var stepTotal: Int
    var semesterLabel: String
    /// JSON: [{\"title\":\"...\",\"isDone\":true}]
    var checklistJSON: String

    init(
        updatedAt: Date = .now,
        percent: Int,
        stepCurrent: Int,
        stepTotal: Int,
        semesterLabel: String,
        checklistJSON: String
    ) {
        self.updatedAt = updatedAt
        self.percent = percent
        self.stepCurrent = stepCurrent
        self.stepTotal = stepTotal
        self.semesterLabel = semesterLabel
        self.checklistJSON = checklistJSON
    }
}
