import SwiftUI

/// «My path» + admission roadmap preview at the top of the Navigator tab (single screen with catalog).
struct NavigatorMyPathSection: View {
    @ObservedObject var session: RoadmapSessionStore
    let focusUniversity: UniversityCatalogItem?
    var onOpenRoadmap: () -> Void
    var onBrowseUniversities: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(NavigatorCopy.myPath)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                Text(NavigatorCopy.pathSectionSubtitle)
                    .font(.system(size: 15))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let university = focusUniversity {
                activePathCard(university: university)
            } else {
                emptyPathCard
            }
        }
    }

    private func activePathCard(university: UniversityCatalogItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(university.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                    Text(session.subtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
                Spacer(minLength: 8)
                Text("\(session.progressPercent)%")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }

            NavigatorProgressBar(value: session.progressPercent, height: 8)

            if session.isLoading, session.stages.isEmpty {
                APIStateViews.sectionLoading("Загружаем прогресс…")
                    .frame(maxWidth: .infinity)
            } else if !session.stages.isEmpty {
                VStack(spacing: 8) {
                    ForEach(session.stages.prefix(3)) { stage in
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

            Button(action: onOpenRoadmap) {
                Text(NavigatorCopy.openRoadmap)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(DS.ColorToken.primaryBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NavigatorTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous)
                .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
        }
    }

    private var emptyPathCard: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(DS.ColorToken.primaryBlue.opacity(0.12))
                    .frame(width: 64, height: 64)
                Image(systemName: "lock.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
            Text(NavigatorCopy.pathEmptyTitle)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)
            Text(NavigatorCopy.pathEmptySubtitle)
                .font(.system(size: 14))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button(action: onBrowseUniversities) {
                Text(NavigatorCopy.browseUniversities)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(DS.ColorToken.primaryBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(NavigatorTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous)
                .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
        }
    }
}
