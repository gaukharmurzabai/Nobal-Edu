import SwiftUI

struct UniversityCatalogView: View {
    @Binding var search: String
    @Binding var filter: UniversityCatalogFilter
    @ObservedObject var store: NavigatorStore
    var showsMyPathSection: Bool = false
    @ObservedObject var pathSession: RoadmapSessionStore
    var focusUniversity: UniversityCatalogItem?
    var onOpenRoadmap: () -> Void = {}
    var onBrowseUniversities: () -> Void = {}
    var onRetryLoad: (() -> Void)? = nil
    /// Каталог push арқылы ашылғанда — «Артқа» (мысалы Home / Navigator).
    var onCatalogBack: (() -> Void)? = nil

    private var universities: [UniversityCatalogItem] {
        store.filtered(search: search, filter: filter)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if showsMyPathSection {
                        NavigatorMyPathSection(
                            session: pathSession,
                            focusUniversity: focusUniversity,
                            onOpenRoadmap: onOpenRoadmap,
                            onBrowseUniversities: {
                                onBrowseUniversities()
                                withAnimation {
                                    proxy.scrollTo("catalog", anchor: .top)
                                }
                            }
                        )
                        .padding(.top, 8)
                        .padding(.bottom, 28)
                    }

                    catalogHeader
                        .id("catalog")

                    NavigatorSearchBar(text: $search)
                        .padding(.top, 20)

                    NavigatorFilterChips(selection: $filter)
                        .padding(.top, 16)

                    APIStateViews.listContent(
                        isLoading: store.isLoading,
                        isEmpty: universities.isEmpty,
                        loadingMessage: "Загружаем каталог…",
                        emptyTitle: "Университеты не найдены",
                        emptySubtitle: "Измените поиск или фильтр.",
                        errorMessage: store.errorMessage,
                        retry: onRetryLoad
                    ) {
                        LazyVStack(spacing: 22) {
                            ForEach(universities) { university in
                                NavigationLink(value: CatalogNavRoute.detail(university)) {
                                    UniversityCatalogCard(university: university)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.top, 24)
                        .animation(.easeInOut(duration: 0.22), value: filter)
                        .animation(.easeInOut(duration: 0.22), value: search)
                    }
                    .padding(.top, store.isLoading && universities.isEmpty ? 24 : 0)
                }
                .padding(.horizontal, NavigatorTheme.Metrics.horizontalPadding)
                .mainTabBottomPadding()
            }
            .scrollIndicators(.hidden)
        }
        .background(NavigatorTheme.pageBackground.ignoresSafeArea())
    }

    private var catalogHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let onCatalogBack {
                NavGlassBackButton(action: onCatalogBack)
                    .padding(.bottom, 4)
            }
            Text(NavigatorCopy.catalogTitle)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(DS.ColorToken.textPrimary)
            Text(NavigatorCopy.catalogSubtitle)
                .font(.system(size: 15))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, showsMyPathSection ? 0 : 8)
    }

}
