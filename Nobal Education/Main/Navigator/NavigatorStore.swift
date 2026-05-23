import Foundation
import SwiftUI

@MainActor
final class NavigatorStore: ObservableObject {
    @Published private(set) var universities: [UniversityCatalogItem] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let api: UniversitiesAPI

    init(api: UniversitiesAPI = UniversitiesAPI()) {
        self.api = api
    }

    /// Локальный каталог из `Resources/Universities` (без API).
    func loadLocalOnly(search: String? = nil) {
        universities = Self.localCatalog(matching: search)
        errorMessage = nil
        isLoading = false
    }

    func load(accessToken: String, search: String? = nil) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        if AppConfig.isAPIBaseURLPlaceholder {
            universities = Self.localCatalog(matching: search)
            errorMessage = nil
            return
        }

        do {
            var page = 1
            var all: [MainUniversityItem] = []
            let trimmedSearch = search?.trimmingCharacters(in: .whitespacesAndNewlines)

            repeat {
                let resp = try await api.list(
                    accessToken: accessToken,
                    page: page,
                    pageSize: 50,
                    search: trimmedSearch?.isEmpty == false ? trimmedSearch : nil
                )
                all.append(contentsOf: resp.data)
                let pageSize = resp.meta?.pageSize ?? 50
                let total = resp.meta?.total ?? all.count
                let loaded = page * pageSize
                if loaded >= total || resp.data.isEmpty || resp.data.count < pageSize { break }
                page += 1
            } while page <= 10

            let merged = UniversityCatalogMerger.build(apiItems: all)
            universities = merged.isEmpty ? Self.localCatalog(matching: search) : Self.filter(merged, search: search)
            errorMessage = nil
        } catch {
            universities = Self.localCatalog(matching: search)
            errorMessage = nil
        }
    }

    private static func localCatalog(matching search: String?) -> [UniversityCatalogItem] {
        filter(UniversityNavigatorData.catalog, search: search)
    }

    private static func filter(_ items: [UniversityCatalogItem], search: String?) -> [UniversityCatalogItem] {
        let q = search?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        guard !q.isEmpty else { return items }
        return items.filter {
            $0.name.lowercased().contains(q) || $0.location.lowercased().contains(q)
        }
    }

    func filtered(search: String, filter: UniversityCatalogFilter) -> [UniversityCatalogItem] {
        var items = universities
        switch filter {
        case .allCountries:
            break
        case .kazakhstan:
            items = items.filter { $0.countryGroup == .kazakhstan }
        case .international:
            items = items.filter { $0.countryGroup == .international }
        }
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return items }
        return items.filter {
            $0.name.lowercased().contains(q) || $0.location.lowercased().contains(q)
        }
    }
}

// MARK: - Merge API + local catalog

enum UniversityCatalogMerger {
    static func build(apiItems: [MainUniversityItem]) -> [UniversityCatalogItem] {
        var result: [UniversityCatalogItem] = []
        var seenKeys: Set<String> = []

        for (index, item) in apiItems.enumerated() {
            let mapped = UniversityCatalogMapper.fromAPI(item, index: index)
            let key = normalizedKey(mapped.name)
            guard !seenKeys.contains(key) else { continue }
            seenKeys.insert(key)
            result.append(mapped)
        }

        for local in UniversityNavigatorData.catalog {
            let key = normalizedKey(local.name)
            guard !seenKeys.contains(key) else { continue }
            seenKeys.insert(key)
            result.append(local)
        }

        return result
    }

    private static func normalizedKey(_ name: String) -> String {
        name.lowercased()
            .replacingOccurrences(of: #"[^a-z0-9а-яё]"#, with: "", options: .regularExpression)
    }
}

enum UniversityCatalogMapper {
    static func fromAPI(_ item: MainUniversityItem, index: Int) -> UniversityCatalogItem {
        let country = item.country.lowercased()
        let isKZ = country.contains("kazakh") || country == "kz" || country.contains("қазақ")
        let location = [item.city, item.country].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
        let admission = item.acceptanceRate.map { Int(min(99.0, max(10.0, 100.0 - $0))) } ?? (72 - index)
        let popularity = min(99, admission + 10)
        let bundledHero = localHeroImage(for: item.name)
        let rank = item.qsRanking ?? (index + 1)

        let mapped = UniversityCatalogItem(
            id: item.id,
            name: item.name,
            location: location.isEmpty ? item.country : location,
            countryGroup: isKZ ? .kazakhstan : .international,
            rank: rank,
            admissionPercent: admission,
            popularityPercent: popularity,
            heroImage: bundledHero,
            logoImage: localLogoImage(for: item.name),
            about: item.description ?? "Подробное описание университета доступно в карточке.",
            remoteHeroURL: item.coverImageUrl,
            remoteLogoURL: item.logoUrl
        )

        guard let local = UniversityNavigatorData.localCatalogItem(matching: mapped) else {
            return mapped
        }

        let trimmedDescription = item.description?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let about = trimmedDescription.isEmpty ? local.about : trimmedDescription

        return UniversityCatalogItem(
            id: item.id,
            name: item.name,
            location: local.location.isEmpty ? mapped.location : local.location,
            countryGroup: local.countryGroup,
            rank: item.qsRanking ?? local.rank,
            admissionPercent: local.admissionPercent,
            popularityPercent: local.popularityPercent,
            heroImage: local.heroImage.isEmpty ? bundledHero : local.heroImage,
            logoImage: local.logoImage ?? localLogoImage(for: item.name),
            about: about,
            remoteHeroURL: item.coverImageUrl ?? local.remoteHeroURL,
            remoteLogoURL: item.logoUrl ?? local.remoteLogoURL
        )
    }

    private static func localLogoImage(for name: String) -> String? {
        let lower = name.lowercased()
        let aliases: [(keys: [String], image: String)] = [
            (["nazarbayev", "назарбаев"], "nazarbayev-university.jpg"),
            (["sdu", "сду"], "sdu-edu-logo.jpg"),
            (["kbtu", "кбту"], "kbtu-logo.png"),
            (["iitu", "муит", "muit"], "iitu-logo.png"),
            (["coventry"], "coventry-university-logo-png_seeklogo-479465.png"),
            (["cardiff"], "cardiff-logo.jpg"),
            (["kimep"], "kimep-logo.png"),
            (["astana it", "aitu"], "astana-it-university-logo.jpg"),
            (["woosong"], "woosong-logo.jpg"),
            (["cuhk", "shenzhen"], "cuhk-logo.png"),
            (["hkbu", "baptist"], "hkbu-logo.png"),
            (["cityu", "city u"], "cityU-logo.jpg"),
            (["seoultech", "seoul tech"], "seoultech-logo.jpg"),
            (["mbzuai"], "MBZUAI-logo.jpg"),
        ]
        for alias in aliases where alias.keys.contains(where: { lower.contains($0) }) {
            return alias.image
        }
        for item in UniversityNavigatorData.catalog {
            if UniversityNavigatorData.namesMatch(item.name, name), let logo = item.logoImage, !logo.isEmpty {
                return logo
            }
        }
        return nil
    }

    private static func localHeroImage(for name: String) -> String {
        let lower = name.lowercased()
        let aliases: [(keys: [String], image: String)] = [
            (["nazarbayev", "назарбаев"], "nu-edu.png"),
            (["sdu", "сду"], "sdu.jpeg"),
            (["kbtu", "кбту"], "kbtu.webp.jpeg"),
            (["iitu", "муит", "muit"], "iitu-bg.jpg"),
            (["coventry"], "coventry.jpeg"),
            (["cardiff"], "cardiff-bg.jpg"),
            (["kimep"], "kimep-bg.png"),
            (["astana it", "aitu"], "aitu.jpg"),
            (["woosong"], "woosong-bg.jpg"),
            (["cuhk", "shenzhen", "шенчжэнь"], "CUHK_SZ_pic_cover.jpg"),
            (["mbzuai"], "MBZUAI-B1-building-1295px-e1657217162929.png"),
            (["hkbu", "baptist"], "hkbu-bg.png"),
            (["cityu", "city u"], "cityU-bg.jpg"),
            (["seoultech", "seoul tech"], "seoultech-bg.jpg"),
        ]
        for alias in aliases where alias.keys.contains(where: { lower.contains($0) }) {
            return alias.image
        }
        for item in UniversityNavigatorData.catalog {
            if UniversityNavigatorData.namesMatch(item.name, name) {
                return item.heroImage
            }
        }
        return ""
    }
}
