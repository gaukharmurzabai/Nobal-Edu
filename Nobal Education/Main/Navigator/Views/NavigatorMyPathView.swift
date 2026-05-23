import SwiftUI

/// Entry screen for the Navigator tab — roadmap preview; catalog opens only via CTA.
struct NavigatorMyPathView: View {
    @EnvironmentObject private var auth: AuthStore
    var onBrowseUniversities: () -> Void
    var onOpenRoadmap: (UniversityCatalogItem) -> Void = { _ in }

    @StateObject private var store = NavigatorStore()
    @StateObject private var pathSession = RoadmapSessionStore()
    @StateObject private var selectionStore = NavigatorSelectionStore()
    @State private var selectionError: String?
    @AppStorage("navigator.focusUniversityId") private var focusUniversityId: String = ""

    private var focusUniversity: UniversityCatalogItem? {
        guard !focusUniversityId.isEmpty else { return nil }
        return store.universities.first { $0.id == focusUniversityId }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let err = store.errorMessage, !err.isEmpty {
                    APIStateViews.error(err) {
                        Task {
                            guard let token = auth.tokens?.accessToken else { return }
                            await store.load(accessToken: token)
                        }
                    }
                    .padding(.bottom, 12)
                }

                header
                    .padding(.top, 8)
                    .padding(.bottom, 16)

                UniversityCatalogCirclesRow(
                    universities: store.universities,
                    selectedId: focusUniversityId.isEmpty ? nil : focusUniversityId,
                    onSelect: { university in
                        Task { await pickUniversity(university) }
                    }
                )
                .padding(.bottom, 20)

                if let university = focusUniversity {
                    activePathBlock(university: university)
                        .padding(.bottom, 28)
                } else {
                    pickUniversityHint
                        .padding(.bottom, 28)
                }

                stagesPreviewSection
            }
            .padding(.horizontal, NavigatorTheme.Metrics.horizontalPadding)
            .mainTabBottomPadding()
        }
        .scrollIndicators(.hidden)
        .background(NavigatorTheme.pageBackground.ignoresSafeArea())
        .task(id: auth.tokens?.accessToken) {
            guard let token = auth.tokens?.accessToken,
                  let studentId = auth.currentUserId else { return }
            await store.load(accessToken: token)
            await syncFocusFromProfile(token: token, studentId: studentId)
            await refreshPathPreview()
        }
        .refreshable {
            guard let token = auth.tokens?.accessToken,
                  let studentId = auth.currentUserId else { return }
            await store.load(accessToken: token)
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
        .onChange(of: focusUniversityId) { _, _ in
            Task { await refreshPathPreview() }
        }
        .onChange(of: store.universities.count) { _, _ in
            Task { await refreshPathPreview() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(NavigatorCopy.myPath)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(DS.ColorToken.textPrimary)
            Text(NavigatorCopy.pathPageSubtitle)
                .font(.system(size: 15))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var pickUniversityHint: some View {
        VStack(spacing: 10) {
            Text(NavigatorCopy.universitiesPickerHint)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .multilineTextAlignment(.center)
            NavigatorPrimaryCTA(title: NavigatorCopy.browseUniversities, action: onBrowseUniversities)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(NavigatorTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous)
                .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
        }
    }

    private func activePathBlock(university: UniversityCatalogItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                if let logo = university.logoImage {
                    UniversityResourceImage(filename: logo, contentMode: .fill)
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(university.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                    Text(sessionSubtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
                Spacer(minLength: 8)
                Text("\(pathSession.progressPercent)%")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }

            NavigatorProgressBar(value: pathSession.progressPercent, height: 8)

            if pathSession.isLoading, pathSession.stages.isEmpty {
                APIStateViews.sectionLoading("Загружаем прогресс…")
                    .frame(maxWidth: .infinity)
            } else if !pathSession.stages.isEmpty {
                VStack(spacing: 8) {
                    ForEach(pathSession.stages.prefix(3)) { stage in
                        HStack {
                            Text(stage.title)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(DS.ColorToken.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Text(stage.badge)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(DS.ColorToken.textSecondary)
                        }
                    }
                }
            }

            NavigatorPrimaryCTA(title: NavigatorCopy.openRoadmap) {
                onOpenRoadmap(university)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NavigatorTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 16, x: 0, y: 6)
        .overlay {
            RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous)
                .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
        }
    }

    private var sessionSubtitle: String {
        pathSession.subtitle.isEmpty ? NavigatorCopy.pathActiveSubtitle : pathSession.subtitle
    }

    private var stagesPreviewSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(NavigatorCopy.stagesPreviewTitle)
                .font(.system(size: 11, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(DS.ColorToken.textSecondary)

            if pathSession.isLoading, pathSession.stages.isEmpty {
                APIStateViews.sectionLoading("Загружаем этапы…")
            } else if pathSession.stages.isEmpty {
                Text(
                    pathSession.emptyMessage
                        ?? pathSession.loadError
                        ?? NavigatorCopy.roadmapEmptySubtitle
                )
                .font(.system(size: 14))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 0) {
                    ForEach(pathSession.stages.prefix(3)) { stage in
                        apiStagePreviewRow(stage)
                        if stage.id != pathSession.stages.prefix(3).last?.id {
                            Divider()
                                .padding(.leading, 52)
                        }
                    }
                }
                .padding(.vertical, 4)
                .background(NavigatorTheme.cardSurface)
                .clipShape(RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous)
                        .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
                }
            }
        }
    }

    private func apiStagePreviewRow(_ stage: RoadmapStageDisplay) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(NavigatorTheme.chipBackground)
                    .frame(width: 38, height: 38)
                Image(systemName: stageIcon(for: stage.kind))
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.45))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(stage.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                Text(stage.subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func stageIcon(for kind: RoadmapStageKind) -> String {
        switch kind {
        case .completed: return "checkmark.circle.fill"
        case .review: return "doc.text.fill"
        case .inProgress: return "arrow.triangle.2.circlepath"
        case .upcoming: return "calendar"
        }
    }

    private func refreshPathPreview() async {
        guard let university = focusUniversity else { return }
        await pathSession.load(auth: auth, university: university)
    }

    private func pickUniversity(_ university: UniversityCatalogItem) async {
        focusUniversityId = university.id
        _ = await selectionStore.selectUniversity(university, auth: auth)
        if let err = selectionStore.lastError {
            selectionError = err
        }
        await refreshPathPreview()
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

#Preview {
    NavigatorMyPathView(onBrowseUniversities: {}, onOpenRoadmap: { _ in })
        .environmentObject(AuthStore())
}
