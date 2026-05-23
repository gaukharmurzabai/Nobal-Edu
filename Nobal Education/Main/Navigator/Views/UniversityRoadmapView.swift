import SwiftUI

struct UniversityRoadmapView: View {
    let university: UniversityCatalogItem
    var onBack: () -> Void

    @EnvironmentObject private var auth: AuthStore
    @StateObject private var session = RoadmapSessionStore()
    @State private var showsAnalytics = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header

                if session.isLoading, !session.hasRoadmapContent {
                    APIStateViews.loading("Загружаем роудмап…")
                } else if let err = session.loadError {
                    APIStateViews.error(err) {
                        Task { await session.load(auth: auth, university: university) }
                    }
                } else if session.needsAssignment || session.emptyMessage != nil {
                    APIStateViews.empty(
                        title: NavigatorCopy.roadmapEmptyTitle,
                        subtitle: session.emptyMessage ?? NavigatorCopy.roadmapEmptySubtitle
                    )
                    assignRoadmapCTA
                }

                urgentCard

                if session.hasRoadmapContent {
                    pathProgressCard

                    Text(NavigatorCopy.admissionStages)
                        .font(.system(size: 20, weight: .bold))
                        .padding(.top, 4)

                    stagesTimeline
                }
            }
            .padding(.horizontal, NavigatorTheme.Metrics.horizontalPadding)
            .padding(.top, 8)
            .mainTabBottomPadding()
        }
        .scrollIndicators(.hidden)
        .background(NavigatorTheme.pageBackground.ignoresSafeArea())
        .navigationBarHidden(true)
        .refreshable { await session.load(auth: auth, university: university) }
        .task { await session.load(auth: auth, university: university) }
        .sheet(isPresented: $showsAnalytics) {
            RoadmapAnalyticsSheet(
                universityName: university.name,
                progressPercent: session.progressPercent,
                stages: session.stages
            )
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            NavGlassBackButton(action: onBack)

            VStack(alignment: .leading, spacing: 4) {
                Text(NavigatorCopy.myRoadmap)
                    .font(.system(size: 28, weight: .bold))
                if let title = session.roadmapTitle, !title.isEmpty {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                        .lineLimit(2)
                }
                Text(session.subtitle)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }

            Spacer(minLength: 8)

            Button {
                guard session.hasRoadmapContent else { return }
                showsAnalytics = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text(NavigatorCopy.analytics)
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(DS.ColorToken.primaryBlue)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(DS.ColorToken.primaryBlue.opacity(0.1))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .opacity(session.hasRoadmapContent ? 1 : 0.45)
            .disabled(!session.hasRoadmapContent)
        }
    }

    private var assignRoadmapCTA: some View {
        Group {
            if session.isAssigning {
                APIStateViews.sectionLoading(NavigatorCopy.assigningRoadmap)
            } else {
                NavigatorPrimaryCTA(title: NavigatorCopy.assignRoadmap) {
                    Task { await session.ensureAssignedAndReload(auth: auth, university: university) }
                }
            }
        }
        .padding(.top, 8)
    }

    // MARK: - Cards

    private var pathProgressCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(NavigatorCopy.pathProgress)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(DS.ColorToken.textSecondary)
                Spacer()
                Text("\(session.progressPercent)%")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
            NavigatorProgressBar(value: session.progressPercent, height: 8)
        }
        .padding(18)
        .background(NavigatorTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
        }
    }

    @ViewBuilder
    private var urgentCard: some View {
        if let urgent = session.urgent {
            HStack(alignment: .top, spacing: 0) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(NavigatorTheme.urgentRed)
                    .frame(width: 4)

                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(NavigatorTheme.urgentRed.opacity(0.12))
                            .frame(width: 40, height: 40)
                        Image(systemName: "exclamationmark")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(NavigatorTheme.urgentRed)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(urgent.title)
                                .font(.system(size: 16, weight: .bold))
                            Spacer()
                            Text(urgent.daysLabel)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(NavigatorTheme.urgentRed)
                        }
                        Text(urgent.subtitle)
                            .font(.system(size: 13))
                            .foregroundStyle(DS.ColorToken.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.leading, 14)
                .padding(.vertical, 14)
                .padding(.trailing, 16)
            }
            .background(NavigatorTheme.cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
            }
        }
    }

    // MARK: - Timeline

    private var stagesTimeline: some View {
        VStack(spacing: 0) {
            if session.isLoading, session.stages.isEmpty {
                APIStateViews.sectionLoading("Загружаем этапы…")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(session.stages.enumerated()), id: \.element.id) { index, stage in
                    RoadmapStageRow(
                        kind: stage.kind,
                        title: stage.title,
                        badge: stage.badge,
                        subtitle: stage.subtitle,
                        isLast: index == session.stages.count - 1
                    )
                }
            }
        }
    }

}

// MARK: - Stage row

private struct RoadmapStageRow: View {
    let kind: RoadmapStageKind
    let title: String
    let badge: String
    let subtitle: String
    let isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            timelineColumn
            stageCard
        }
        .padding(.bottom, isLast ? 0 : 14)
    }

    private var timelineColumn: some View {
        VStack(spacing: 0) {
            stageIcon
            if !isLast {
                Rectangle()
                    .fill(DS.ColorToken.primaryBlue.opacity(0.15))
                    .frame(width: 2)
                    .frame(minHeight: 24)
                    .padding(.top, 6)
            }
        }
        .frame(width: 36)
    }

    @ViewBuilder
    private var stageIcon: some View {
        switch kind {
        case .completed:
            Circle()
                .fill(DS.ColorToken.primaryBlue)
                .frame(width: 36, height: 36)
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                }
        case .review:
            stageRing {
                Image(systemName: "doc.text.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
        case .inProgress:
            stageRing {
                Circle()
                    .fill(DS.ColorToken.primaryBlue)
                    .frame(width: 10, height: 10)
            }
        case .upcoming:
            stageRing {
                Image(systemName: "calendar")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.6))
            }
        }
    }

    private func stageRing<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        Circle()
            .strokeBorder(DS.ColorToken.primaryBlue.opacity(kindIsUpcoming ? 0.2 : 0.5), lineWidth: 2)
            .background(Circle().fill(NavigatorTheme.cardSurface))
            .frame(width: 36, height: 36)
            .overlay { content() }
    }

    private var kindIsUpcoming: Bool {
        if case .upcoming = kind { return true }
        return false
    }

    private var stageCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(titleColor)
                Spacer(minLength: 8)
                Text(badge)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(badgeColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(badgeBackground)
                    .clipShape(Capsule())
            }

            if case .upcoming = kind {
                HStack(spacing: 4) {
                    Image(systemName: "alarm")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(NavigatorTheme.urgentRed)
                    Text(subtitle)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(NavigatorTheme.urgentRed)
                }
            } else {
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }

            if case .inProgress(let percent, _) = kind {
                HStack(spacing: 10) {
                    NavigatorProgressBar(value: percent, height: 5)
                    Text("\(percent)%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                        .frame(width: 36, alignment: .trailing)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(kindIsUpcoming ? 0.03 : 0.06), radius: 8, y: 3)
        .opacity(kindIsUpcoming ? 0.88 : 1)
    }

    private var titleColor: Color {
        switch kind {
        case .inProgress: return DS.ColorToken.primaryBlue
        case .upcoming: return DS.ColorToken.textSecondary
        default: return DS.ColorToken.textPrimary
        }
    }

    private var badgeColor: Color {
        switch kind {
        case .completed, .inProgress: return DS.ColorToken.primaryBlue
        case .review, .upcoming: return DS.ColorToken.textSecondary
        }
    }

    private var badgeBackground: Color {
        switch kind {
        case .completed: return DS.ColorToken.primaryBlue.opacity(0.12)
        case .inProgress: return DS.ColorToken.primaryBlue.opacity(0.1)
        case .review, .upcoming: return NavigatorTheme.chipBackground
        }
    }
}

// MARK: - Analytics sheet

private struct RoadmapAnalyticsSheet: View {
    let universityName: String
    let progressPercent: Int
    let stages: [RoadmapStageDisplay]

    @Environment(\.dismiss) private var dismiss

    private var completedCount: Int {
        stages.filter {
            if case .completed = $0.kind { return true }
            return false
        }.count
    }

    var body: some View {
        NavigationStack {
            List {
                Section(universityName) {
                    LabeledContent("Прогресс пути", value: "\(progressPercent)%")
                    LabeledContent("Этапов завершено", value: "\(completedCount) из \(stages.count)")
                }
                Section("Этапы") {
                    ForEach(stages) { stage in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(stage.title)
                                .font(.system(size: 15, weight: .semibold))
                            Text(stage.badge)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(DS.ColorToken.textSecondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle(NavigatorCopy.analytics)
            .navigationBarTitleDisplayMode(.inline)
            .navigationIconOnlyBack()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
