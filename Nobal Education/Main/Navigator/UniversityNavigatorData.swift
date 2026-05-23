import Foundation

enum UniversityCatalogFilter: String, CaseIterable, Identifiable {
    case allCountries = "All countries"
    case kazakhstan = "Kazakhstan"
    case international = "International"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .allCountries: return "Все страны"
        case .kazakhstan: return "ВУЗы Казахстана"
        case .international: return "Зарубежные"
        }
    }

    var icon: String {
        switch self {
        case .allCountries: return "globe"
        case .kazakhstan: return "building.columns.fill"
        case .international: return "airplane"
        }
    }
}

enum UniversityCountryGroup: Equatable {
    case kazakhstan
    case international
}

struct UniversityCatalogItem: Identifiable, Hashable {
    let id: String
    let name: String
    let location: String
    let countryGroup: UniversityCountryGroup
    let rank: Int
    let admissionPercent: Int
    let popularityPercent: Int
    let heroImage: String
    let logoImage: String?
    let about: String
    let remoteHeroURL: String?
    let remoteLogoURL: String?

    init(
        id: String,
        name: String,
        location: String,
        countryGroup: UniversityCountryGroup,
        rank: Int,
        admissionPercent: Int,
        popularityPercent: Int,
        heroImage: String,
        logoImage: String?,
        about: String,
        remoteHeroURL: String? = nil,
        remoteLogoURL: String? = nil
    ) {
        self.id = id
        self.name = name
        self.location = location
        self.countryGroup = countryGroup
        self.rank = rank
        self.admissionPercent = admissionPercent
        self.popularityPercent = popularityPercent
        self.heroImage = heroImage
        self.logoImage = logoImage
        self.about = about
        self.remoteHeroURL = remoteHeroURL
        self.remoteLogoURL = remoteLogoURL
    }
}

enum UniversityNavigatorData {
    static let subfolder = "Resources/Universities"

    /// «Для студентов» — общие фото для всех вузов (`Resources/Universities/`).
    static let studentLifeCampusImage = "Image 1.jpg"
    static let studentLifeDormitoryImage = "Image.jpg"

    /// ВУЗы Казахстана + зарубежные партнёры.
    static let catalog: [UniversityCatalogItem] =
        KazakhstanUniversitiesCatalog.catalogItems + AbroadUniversitiesCatalog.catalogItems

    /// Локальная карточка по id или названию (для обогащения ответа API).
    static func localCatalogItem(matching item: UniversityCatalogItem) -> UniversityCatalogItem? {
        catalog.first { local in
            local.id == item.id || namesMatch(local.name, item.name)
        }
    }

    static func namesMatch(_ a: String, _ b: String) -> Bool {
        let la = a.lowercased()
        let lb = b.lowercased()
        if la == lb { return true }
        let aliases: [(String, [String])] = [
            ("nazarbayev", ["назарбаев", "nu "]),
            ("sdu", ["сду", "sdu university"]),
            ("kbtu", ["кбту", "казахстанско-британ"]),
            ("муит", ["iitu", "international it", "международный университет информационных"]),
            ("coventry", ["ковентри"]),
            ("cardiff", ["кардифф"]),
            ("astana it", ["aitu", "astana it university"]),
            ("woosong", ["вусон"]),
            ("kimep", ["кимеп", "kazakhstan institute of management"]),
            ("cuhk", ["shenzhen", "шенчжэнь", "chinese university"]),
            ("mbzuai", ["mohamed bin zayed"]),
            ("hkbu", ["baptist", "hong kong baptist"]),
            ("cityu", ["city university of hong kong", "city u"]),
            ("seoultech", ["seoul national university of science", "seoul tech"]),
        ]
        for (_, keys) in aliases {
            let aHit = keys.contains { la.contains($0) }
            let bHit = keys.contains { lb.contains($0) }
            if aHit && bHit { return true }
        }
        let minLen = min(la.count, lb.count, 8)
        guard minLen >= 4 else { return false }
        return la.contains(lb.prefix(minLen)) || lb.contains(la.prefix(minLen))
    }

    static func filtered(search: String, filter: UniversityCatalogFilter) -> [UniversityCatalogItem] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)

        return catalog.filter { item in
            let matchesRegion: Bool = switch filter {
            case .allCountries: true
            case .kazakhstan: item.countryGroup == .kazakhstan
            case .international: item.countryGroup == .international
            }

            let matchesSearch = query.isEmpty
                || item.name.localizedCaseInsensitiveContains(query)
                || item.location.localizedCaseInsensitiveContains(query)

            return matchesRegion && matchesSearch
        }
    }
}
