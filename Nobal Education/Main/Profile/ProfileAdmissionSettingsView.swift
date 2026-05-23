import SwiftUI

// MARK: - Models

private struct AdmissionTargetUniversity: Codable, Identifiable, Hashable {
    let id: String
    let name: String
}

private enum EducationLevel: String, CaseIterable, Identifiable {
    case bachelor = "Бакалавриат"
    case master = "Магистратура"
    case phd = "PhD"

    var id: String { rawValue }
}

private enum AdmissionSemester: String, CaseIterable, Identifiable {
    case fall2024 = "Осень 2024"
    case spring2025 = "Весна 2025"

    var id: String { rawValue }

    var dateRange: String {
        switch self {
        case .fall2024: return "Сентябрь — Декабрь"
        case .spring2025: return "Январь — Май"
        }
    }

    var icon: String {
        switch self {
        case .fall2024: return "leaf.fill"
        case .spring2025: return "drop.fill"
        }
    }
}

private enum AdmissionSettingsParser {
    static func universities(from notes: String?) -> [String] {
        guard let notes, let range = notes.range(of: "вузы:") else { return [] }
        let tail = notes[range.upperBound...]
        let chunk = tail.split(separator: ";").first.map(String.init) ?? String(tail)
        return chunk
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0 != "—" }
    }

    static func semester(from notes: String?) -> AdmissionSemester? {
        guard let notes else { return nil }
        for sem in AdmissionSemester.allCases where notes.contains(sem.rawValue) {
            return sem
        }
        return nil
    }

    static func scholarships(from notes: String?) -> Bool? {
        guard let notes else { return nil }
        if notes.contains("стипендии: true") { return true }
        if notes.contains("стипендии: false") { return false }
        return nil
    }

    static func countries(from notes: String?) -> [String] {
        guard let notes, let range = notes.range(of: "страны:") else { return [] }
        let tail = notes[range.upperBound...]
        let chunk = tail.split(separator: ";").first.map(String.init) ?? String(tail)
        return chunk
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

// MARK: - Screen

struct ProfileAdmissionSettingsView: View {
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore

    @AppStorage("profile.admission.level") private var levelRaw = EducationLevel.master.rawValue
    @AppStorage("profile.admission.specialty") private var specialty = ""
    @AppStorage("profile.admission.scholarships") private var scholarships = true
    @AppStorage("profile.admission.semester") private var semesterRaw = AdmissionSemester.fall2024.rawValue
    @AppStorage("profile.admission.targetsJSON") private var targetsJSON = "[]"
    @AppStorage("profile.admission.countries") private var countriesRaw = "США|Великобритания"

    @State private var targetUniversities: [AdmissionTargetUniversity] = []
    @State private var countries: Set<String> = []
    @State private var showUniversityPicker = false
    @State private var isSaving = false
    @State private var saveError: String?
    @State private var savedBanner = false
    @State private var didApplyRemoteProfile = false

    private let profileAPI = ProfileAPI()
    private let maxUniversities = 5
    private let countryOptions = ["США", "Великобритания", "Канада", "Германия"]

    private var level: EducationLevel {
        EducationLevel.allCases.first { $0.rawValue == levelRaw } ?? .master
    }

    private var semester: AdmissionSemester {
        AdmissionSemester.allCases.first { $0.rawValue == semesterRaw } ?? .fall2024
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                subtitleHeader

                universitiesSection
                educationLevelSection
                specialtySection
                countriesSection
                scholarshipsSection
                semesterSection

                statusMessages

                ProfileStickyButton(title: "Сохранить настройки", isLoading: isSaving) {
                    Task { await save() }
                }
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 6)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Настройки поступления")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .task { await loadProfile() }
        .onAppear { bootstrapLocalState() }
        .sheet(isPresented: $showUniversityPicker, onDismiss: { persistTargets() }) {
            AdmissionUniversityPickerSheet(
                selected: $targetUniversities,
                catalog: catalogItems,
                maxSelection: maxUniversities
            )
        }
    }

    // MARK: - Header

    private var subtitleHeader: some View {
        Text("Настройте ваш путь к образованию мечты")
            .font(.system(size: 14, weight: .regular))
            .foregroundStyle(DS.ColorToken.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var statusMessages: some View {
        if let saveError {
            Text(saveError)
                .font(.system(size: 13))
                .foregroundStyle(.red.opacity(0.9))
        }
        if savedBanner {
            Text("Настройки сохранены")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.green.opacity(0.9))
        }
    }

    // MARK: - Целевые ВУЗы

    private var universitiesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Целевые ВУЗы")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(targetUniversities) { uni in
                        universityTile(uni)
                    }

                    if targetUniversities.count < maxUniversities {
                        addUniversityButton
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var addUniversityButton: some View {
        Button {
            showUniversityPicker = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(DS.ColorToken.primaryBlue)
                .frame(width: 72, height: 108)
                .background(DS.ColorToken.primaryBlue.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Добавить вуз")
    }

    private func universityTile(_ uni: AdmissionTargetUniversity) -> some View {
        let catalog = catalogItem(for: uni)
        return ZStack(alignment: .topTrailing) {
            VStack(spacing: 10) {
                logoView(for: catalog, name: uni.name)
                    .frame(width: 48, height: 48)

                Text(shortUniversityName(uni.name))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .frame(width: 88, height: 108)
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
            .profileCardSurface(cornerRadius: 16)

            Button {
                removeUniversity(uni)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .frame(width: 22, height: 22)
                    .background(DS.ColorToken.elevatedSurface)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
            }
            .buttonStyle(.plain)
            .offset(x: 6, y: -6)
        }
    }

    @ViewBuilder
    private func logoView(for catalog: UniversityCatalogItem?, name: String) -> some View {
        if let logo = catalog?.logoImage, !logo.isEmpty {
            UniversityResourceImage(filename: logo, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(DS.ColorToken.fieldBG)
                .overlay {
                    Text(String(name.prefix(1)).uppercased())
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                }
        }
    }

    // MARK: - Уровень обучения

    private var educationLevelSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Уровень обучения")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(EducationLevel.allCases) { item in
                        levelPill(item)
                    }
                }
            }
        }
    }

    private func levelPill(_ item: EducationLevel) -> some View {
        let selected = level == item
        return Button {
            levelRaw = item.rawValue
        } label: {
            Text(item.rawValue)
                .font(.system(size: 14, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? .white : DS.ColorToken.textPrimary)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(selected ? DS.ColorToken.primaryBlue : DS.ColorToken.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(selected ? Color.clear : DS.ColorToken.cardStroke, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Специальность

    private var specialtySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Специальность")

            HStack(spacing: 12) {
                Image(systemName: "graduationcap.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(DS.ColorToken.primaryBlue.opacity(0.55))

                TextField(
                    "",
                    text: $specialty,
                    prompt: Text("Напр.: компьютерные науки")
                        .foregroundStyle(DS.ColorToken.textSecondary)
                )
                .font(.system(size: 16))
                .foregroundStyle(DS.ColorToken.textPrimary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .profileCardSurface(cornerRadius: 14)
        }
    }

    // MARK: - Страны

    private var countriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Страны обучения")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(countryOptions, id: \.self) { country in
                    countryCell(country)
                }
            }
        }
    }

    private func countryCell(_ country: String) -> some View {
        let checked = countries.contains(country)
        return Button {
            if checked {
                countries.remove(country)
            } else {
                countries.insert(country)
            }
            persistCountries()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: checked ? "checkmark.square.fill" : "square")
                    .font(.system(size: 20))
                    .foregroundStyle(checked ? DS.ColorToken.primaryBlue : DS.ColorToken.textSecondary.opacity(0.5))
                Text(country)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .profileCardSurface(cornerRadius: 12)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Стипендии

    private var scholarshipsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Стипендии и гранты")

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Интересуюсь финансовой помощью")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                }
                Spacer()
                Toggle("", isOn: $scholarships)
                    .labelsHidden()
                    .tint(DS.ColorToken.primaryBlue)
            }
            .padding(16)
            .profileCardSurface()
        }
    }

    // MARK: - Семестр

    private var semesterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Семестр поступления")

            HStack(spacing: 12) {
                ForEach(AdmissionSemester.allCases) { item in
                    semesterCard(item)
                }
            }
        }
    }

    private func semesterCard(_ item: AdmissionSemester) -> some View {
        let selected = semester == item
        return Button {
            semesterRaw = item.rawValue
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: item.icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(selected ? DS.ColorToken.primaryBlue : DS.ColorToken.textSecondary.opacity(0.55))

                Text(item.rawValue)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textPrimary)

                Text(item.dateRange)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(selected ? DS.ColorToken.primaryBlue : DS.ColorToken.cardStroke, lineWidth: selected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(DS.ColorToken.textPrimary)
    }

    // MARK: - Data

    private var catalogItems: [UniversityCatalogItem] {
        if mainDashboard.universities.isEmpty {
            return UniversityNavigatorData.catalog
        }
        return UniversityCatalogMerger.build(apiItems: mainDashboard.universities)
    }

    private func catalogItem(for target: AdmissionTargetUniversity) -> UniversityCatalogItem? {
        catalogItems.first {
            $0.id == target.id
                || $0.name == target.name
                || UniversityNavigatorData.namesMatch($0.name, target.name)
        }
    }

    private func catalogItem(named name: String) -> UniversityCatalogItem? {
        catalogItems.first {
            $0.name.localizedCaseInsensitiveContains(name)
                || name.localizedCaseInsensitiveContains($0.name)
        }
    }

    private func shortUniversityName(_ name: String) -> String {
        name
            .replacingOccurrences(of: " University", with: "")
            .replacingOccurrences(of: "Universität", with: "")
    }

    private func bootstrapLocalState() {
        if targetUniversities.isEmpty {
            targetUniversities = decodeTargets()
        }
        if countries.isEmpty {
            countries = Set(
                countriesRaw
                    .split(separator: "|")
                    .map { String($0).trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
            )
            if countries.isEmpty {
                countries = ["США", "Великобритания"]
            }
        }
    }

    private func loadProfile() async {
        guard let token = auth.tokens?.accessToken,
              let userId = auth.currentUserId else { return }

        guard let profile = try? await profileAPI.fetchStudentProfile(accessToken: token, studentId: userId) else {
            return
        }

        if !didApplyRemoteProfile {
            didApplyRemoteProfile = true

            if let major = profile.targetMajor, !major.isEmpty {
                specialty = major
            }

            if let group = profile.groupType,
               EducationLevel.allCases.contains(where: { $0.rawValue == group }) {
                levelRaw = group
            }

            if let sem = AdmissionSettingsParser.semester(from: profile.notes) {
                semesterRaw = sem.rawValue
            }

            if let grant = AdmissionSettingsParser.scholarships(from: profile.notes) {
                scholarships = grant
            }

            let parsedCountries = AdmissionSettingsParser.countries(from: profile.notes)
            if !parsedCountries.isEmpty {
                countries = Set(parsedCountries)
                persistCountries()
            } else if let single = profile.targetCountry, !single.isEmpty {
                countries.insert(single)
                persistCountries()
            }

            let uniNames = AdmissionSettingsParser.universities(from: profile.notes)
            if !uniNames.isEmpty {
                targetUniversities = uniNames.compactMap { name in
                    if let item = catalogItem(named: name) {
                        return AdmissionTargetUniversity(id: item.id, name: item.name)
                    }
                    return AdmissionTargetUniversity(id: UUID().uuidString, name: name)
                }
                persistTargets()
            } else if targetUniversities.isEmpty {
                targetUniversities = decodeTargets()
            }
        }
    }

    private func save() async {
        guard let token = auth.tokens?.accessToken,
              let userId = auth.currentUserId else {
            saveError = "Сессия не найдена."
            return
        }

        guard !countries.isEmpty else {
            saveError = "Выберите хотя бы одну страну обучения."
            return
        }

        isSaving = true
        saveError = nil
        defer { isSaving = false }

        persistTargets()
        persistCountries()

        let major = specialty.trimmingCharacters(in: .whitespacesAndNewlines)
        let countryList = countryOptions.filter { countries.contains($0) }
        let primaryCountry = countryList.first ?? countries.sorted().first
        let uniNames = targetUniversities.map(\.name).joined(separator: ", ")

        let notes = [
            "Семестр: \(semester.rawValue)",
            "стипендии: \(scholarships)",
            "страны: \(countryList.joined(separator: ", "))",
            "вузы: \(uniNames.isEmpty ? "—" : uniNames)",
        ].joined(separator: "; ")

        do {
            try await profileAPI.updateStudentProfile(
                accessToken: token,
                studentId: userId,
                body: ProfileUpdateRequest(
                    groupType: level.rawValue,
                    courseYear: nil,
                    gpa: nil,
                    ieltsPassed: nil,
                    ieltsScore: nil,
                    satPassed: nil,
                    satScore: nil,
                    targetCountry: primaryCountry,
                    targetMajor: major.isEmpty ? nil : major,
                    notes: notes
                )
            )
            savedBanner = true
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            savedBanner = false
        } catch {
            saveError = (error as? LocalizedError)?.errorDescription ?? "Не удалось сохранить."
        }
    }

    private func removeUniversity(_ uni: AdmissionTargetUniversity) {
        targetUniversities.removeAll { $0.id == uni.id }
        persistTargets()
    }

    private func persistTargets() {
        guard let data = try? JSONEncoder().encode(targetUniversities),
              let json = String(data: data, encoding: .utf8) else { return }
        targetsJSON = json
    }

    private func decodeTargets() -> [AdmissionTargetUniversity] {
        guard let data = targetsJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([AdmissionTargetUniversity].self, from: data) else {
            return []
        }
        return decoded
    }

    private func persistCountries() {
        countriesRaw = countryOptions.filter { countries.contains($0) }.joined(separator: "|")
    }
}

// MARK: - Picker

private struct AdmissionUniversityPickerSheet: View {
    @Binding var selected: [AdmissionTargetUniversity]
    let catalog: [UniversityCatalogItem]
    let maxSelection: Int

    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    private var filtered: [UniversityCatalogItem] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return catalog }
        return catalog.filter {
            $0.name.lowercased().contains(q) || $0.location.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { uni in
                Button {
                    toggle(uni)
                } label: {
                    HStack(spacing: 12) {
                        pickerLogo(uni)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(uni.name)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(DS.ColorToken.textPrimary)
                            Text(uni.location)
                                .font(.system(size: 13))
                                .foregroundStyle(DS.ColorToken.textSecondary)
                        }
                        Spacer()
                        if selected.contains(where: { $0.id == uni.id }) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(DS.ColorToken.primaryBlue)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .searchable(text: $search, prompt: "Поиск вуза")
            .navigationTitle("Целевые ВУЗы")
            .navigationBarTitleDisplayMode(.inline)
            .navigationIconOnlyBack()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func pickerLogo(_ uni: UniversityCatalogItem) -> some View {
        if let logo = uni.logoImage, !logo.isEmpty {
            UniversityResourceImage(filename: logo, contentMode: .fit)
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(DS.ColorToken.fieldBG)
                .frame(width: 40, height: 40)
                .overlay {
                    Text(String(uni.name.prefix(1)))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                }
        }
    }

    private func toggle(_ uni: UniversityCatalogItem) {
        if let idx = selected.firstIndex(where: { $0.id == uni.id }) {
            selected.remove(at: idx)
        } else if selected.count < maxSelection {
            selected.append(AdmissionTargetUniversity(id: uni.id, name: uni.name))
        }
    }
}
