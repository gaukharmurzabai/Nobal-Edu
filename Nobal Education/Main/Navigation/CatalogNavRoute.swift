import Foundation

/// Біркелкі навигация: каталог → detail → roadmap (артқа стек жұмыс істейді).
enum CatalogNavRoute: Hashable {
    case detail(UniversityCatalogItem)
    case roadmap(UniversityCatalogItem)
}
