import Foundation

enum UniversityDetailMapper {
    /// Merges API programs into requirement cards; keeps bundled extras as fallback.
    static func mergedExtras(
        bundled: UniversityDetailExtras,
        programs: [UniversityProgramOut]
    ) -> UniversityDetailExtras {
        guard !programs.isEmpty else { return bundled }

        var additional = bundled.additional
        for program in programs.prefix(4) {
            if let ielts = program.minIelts, ielts > 0 {
                let key = "IELTS-\(program.id)"
                if !additional.contains(where: { $0.id.contains("IELTS") }) {
                    additional.append(UniversityAdditionalItem(
                        title: "IELTS",
                        value: "от \(formatScore(ielts))+",
                        footnote: "\(program.displayTitle): Academic, минимум \(formatScore(ielts)).",
                        topRank: additional.isEmpty ? 1 : nil
                    ))
                }
                _ = key
            }
            if let sat = program.minSat, sat > 0 {
                if !additional.contains(where: { $0.title.uppercased().contains("SAT") }) {
                    additional.append(UniversityAdditionalItem(
                        title: "SAT",
                        value: "от \(sat.formatted())+",
                        footnote: "Можно вместо внутреннего экзамена для бакалавриата.",
                        topRank: nil
                    ))
                }
            }
            if let stipend = program.scholarshipInfo?.trimmingCharacters(in: .whitespacesAndNewlines),
               !stipend.isEmpty,
               !additional.contains(where: { $0.title.uppercased().contains("СТИПЕНД") }) {
                additional.append(UniversityAdditionalItem(
                    title: "Стипендия",
                    value: stipend,
                    footnote: "Условия гранта зависят от программы.",
                    topRank: nil
                ))
            }
        }

        let programNames = programs.map(\.displayTitle)
        let mergedPrograms = programNames.isEmpty ? bundled.programs : programNames

        return UniversityDetailExtras(
            programs: mergedPrograms,
            studentLifeTitle: bundled.studentLifeTitle,
            studentLifeCards: bundled.studentLifeCards,
            faculties: bundled.faculties.isEmpty
                ? programs.prefix(5).map { programFacultyRow($0) }
                : bundled.faculties,
            additional: additional.isEmpty ? bundled.additional : additional,
            dormitoryDetail: bundled.dormitoryDetail,
            activities: bundled.activities
        )
    }

    private static func programFacultyRow(_ program: UniversityProgramOut) -> UniversityFacultyItem {
        let icon: String
        let accent: FacultyAccent
        if let field = program.field?.lowercased() {
            if field.contains("medic") {
                icon = "cross.case.fill"
                accent = .red
            } else if field.contains("engineer") || field.contains("computer") {
                icon = "gearshape.fill"
                accent = .blue
            } else if field.contains("business") || field.contains("econom") {
                icon = "chart.bar.fill"
                accent = .green
            } else {
                icon = "book.fill"
                accent = .purple
            }
        } else {
            icon = "graduationcap.fill"
            accent = .blue
        }
        return UniversityFacultyItem(name: program.name, icon: icon, topRank: nil, accent: accent)
    }

    private static func formatScore(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", value)
            : String(format: "%.1f", value)
    }
}
