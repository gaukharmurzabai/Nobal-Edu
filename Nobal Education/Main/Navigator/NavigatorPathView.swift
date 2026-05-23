import SwiftUI

struct NavigatorPathView: View {
    @State private var path = NavigationPath()
    @State private var openFocusedRoadmapOnAppear = false

    var body: some View {
        NavigationStack(path: $path) {
            NavigatorMyPathView(
                onBrowseUniversities: {
                    openFocusedRoadmapOnAppear = false
                    path.append(NavigatorRoute.catalog)
                },
                onOpenRoadmap: { university in
                    path.append(NavigatorRoute.roadmap(university))
                }
            )
            .navigationDestination(for: NavigatorRoute.self) { route in
                switch route {
                case .catalog:
                    UniversityCatalogFlowView(
                        opensRoadmapOnSelect: true,
                        onExitCatalog: {
                            if !path.isEmpty { path.removeLast() }
                        },
                        openFocusedRoadmapOnAppear: openFocusedRoadmapOnAppear
                    )
                    .onDisappear { openFocusedRoadmapOnAppear = false }
                case .roadmap(let university):
                    UniversityRoadmapView(university: university) {
                        if !path.isEmpty { path.removeLast() }
                    }
                    .suppressesMainBottomBar()
                }
            }
        }
    }
}

#Preview {
    NavigatorPathView()
        .environmentObject(AuthStore())
}
