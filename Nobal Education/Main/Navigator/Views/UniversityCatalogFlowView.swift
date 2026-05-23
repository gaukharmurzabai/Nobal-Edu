import SwiftUI

/// Shared catalog → detail → roadmap flow (Home + Navigator).
struct UniversityCatalogFlowView: View {
    @EnvironmentObject private var auth: AuthStore
    var opensRoadmapOnSelect: Bool = false
    /// Каталог сыртқы стектен ашылғанда — тізімнен «Артқа» (мысалы Navigator таб).
    var onExitCatalog: (() -> Void)? = nil
    /// After «Открыть роудмап» on «Мой путь» — сразу роудмап выбранного ВУЗа.
    var openFocusedRoadmapOnAppear: Bool = false

    @StateObject private var store = NavigatorStore()
    @StateObject private var pathSession = RoadmapSessionStore()
    @StateObject private var selectionStore = NavigatorSelectionStore()
    @State private var search = ""
    @State private var filter: UniversityCatalogFilter = .allCountries
    @State private var path = NavigationPath()
    @State private var selectionError: String?
    @State private var didAutoOpenFocusedRoadmap = false
    @State private var searchLoadTask: Task<Void, Never>?
    @AppStorage("navigator.focusUniversityId") private var focusUniversityId: String = ""

    private var focusUniversity: UniversityCatalogItem? {
        guard !focusUniversityId.isEmpty else { return nil }
        return store.universities.first { $0.id == focusUniversityId }
    }

    var body: some View {
        NavigationStack(path: $path) {
            catalogBody
                .navigationDestination(for: CatalogNavRoute.self, destination: catalogDestination)
        }
        .task(id: auth.tokens?.accessToken) {
            guard let token = auth.tokens?.accessToken else {
                store.loadLocalOnly()
                return
            }
            guard let studentId = auth.currentUserId else {
                await store.load(accessToken: token)
                return
            }
            await store.load(accessToken: token)
            await syncFocusFromProfile(token: token, studentId: studentId)
            await refreshPathPreview()
            tryOpenFocusedRoadmapIfNeeded()
        }
        .refreshable {
            guard let token = auth.tokens?.accessToken else {
                store.loadLocalOnly(search: search)
                return
            }
            guard let studentId = auth.currentUserId else {
                await store.load(accessToken: token, search: search)
                return
            }
            await store.load(accessToken: token, search: search)
            await syncFocusFromProfile(token: token, studentId: studentId)
            await refreshPathPreview()
        }
        .alert("Не удалось сохранить", isPresented: Binding(
            get: { selectionError != nil },
            set: { if !$0 { selectionError = nil } }
        )) {
            Button("ОК", role: .cancel) { selectionError = nil }
        } message: {
            Text(selectionError ?? "")
        }
        .onChange(of: search) { _, newValue in
            searchLoadTask?.cancel()
            guard let token = auth.tokens?.accessToken else {
                store.loadLocalOnly(search: newValue)
                return
            }
            searchLoadTask = Task {
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    try? await Task.sleep(nanoseconds: 350_000_000)
                }
                guard !Task.isCancelled else { return }
                await store.load(accessToken: token, search: newValue)
            }
        }
        .onChange(of: focusUniversityId) { _, _ in
            Task { await refreshPathPreview() }
            tryOpenFocusedRoadmapIfNeeded()
        }
        .onChange(of: store.universities.count) { _, _ in
            Task { await refreshPathPreview() }
            tryOpenFocusedRoadmapIfNeeded()
        }
    }

    private func tryOpenFocusedRoadmapIfNeeded() {
        guard openFocusedRoadmapOnAppear, opensRoadmapOnSelect, !didAutoOpenFocusedRoadmap,
              let uni = focusUniversity else { return }
        didAutoOpenFocusedRoadmap = true
        path.append(CatalogNavRoute.roadmap(uni))
    }

    @ViewBuilder
    private func catalogDestination(_ route: CatalogNavRoute) -> some View {
        switch route {
        case .detail(let university):
            UniversityDetailView(
                university: university,
                onBack: { if !path.isEmpty { path.removeLast() } }
            ) {
                Task {
                    let ok = await selectionStore.selectUniversity(university, auth: auth)
                    focusUniversityId = university.id
                    await refreshPathPreview()
                    if !ok {
                        selectionError = selectionStore.lastError
                    }
                    if opensRoadmapOnSelect {
                        path.append(CatalogNavRoute.roadmap(university))
                    }
                }
            }
            .suppressesMainBottomBar()
        case .roadmap(let university):
            UniversityRoadmapView(university: university) {
                if !path.isEmpty { path.removeLast() }
            }
            .suppressesMainBottomBar()
        }
    }

    private var catalogBody: some View {
        UniversityCatalogView(
            search: $search,
            filter: $filter,
            store: store,
            showsMyPathSection: false,
            pathSession: pathSession,
            focusUniversity: focusUniversity,
            onOpenRoadmap: {
                if let uni = focusUniversity {
                    path.append(CatalogNavRoute.roadmap(uni))
                }
            },
            onBrowseUniversities: {},
            onRetryLoad: {
                guard let token = auth.tokens?.accessToken else { return }
                Task { await store.load(accessToken: token, search: search) }
            },
            onCatalogBack: onExitCatalog
        )
    }

    private func refreshPathPreview() async {
        guard opensRoadmapOnSelect, let university = focusUniversity else { return }
        await pathSession.load(auth: auth, university: university)
    }

    private func syncFocusFromProfile(token: String, studentId: String) async {
        guard let profile = try? await ProfileAPI().fetchStudentProfile(
            accessToken: token,
            studentId: studentId
        ) else { return }
        let synced = selectionStore.syncFocusId(
            profileNotes: profile.notes,
            catalog: store.universities,
            currentFocusId: focusUniversityId
        )
        if !synced.isEmpty, synced != focusUniversityId {
            focusUniversityId = synced
        }
    }
}

/// Push catalog from Home without switching tabs.
struct UniversityCatalogScreen: View {
    @Environment(\.dismiss) private var dismiss
    var opensRoadmapOnSelect: Bool = true

    var body: some View {
        UniversityCatalogFlowView(
            opensRoadmapOnSelect: opensRoadmapOnSelect,
            onExitCatalog: { dismiss() }
        )
        .navigationBarHidden(true)
    }
}
