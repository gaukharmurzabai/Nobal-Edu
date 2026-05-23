import SwiftUI

struct UniversityCatalogCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let university: UniversityCatalogItem

    private var admissionLabel: String {
        NavigatorCopy.admissionSuccess
    }

    private var showsRank: Bool {
        university.rank > 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            heroSection
            detailsSection
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NavigatorTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: NavigatorTheme.Metrics.cardRadius, style: .continuous)
                .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
        }
        .shadow(color: DS.cardShadowColor(for: colorScheme), radius: 12, x: 0, y: 6)
    }

    private var heroSection: some View {
        ZStack(alignment: .bottomLeading) {
            UniversityMediaImage(
                bundledFilename: university.heroImage,
                remoteURL: university.remoteHeroURL
            )
            .frame(height: NavigatorTheme.Metrics.catalogImageHeight)
            .frame(maxWidth: .infinity)
            .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.25), NavigatorTheme.heroScrim],
                startPoint: .top,
                endPoint: .bottom
            )

            if showsRank {
                NavigatorRankBadge(rank: university.rank, style: .catalog)
                    .padding(12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }

            HStack(alignment: .bottom, spacing: 12) {
                logoView
                VStack(alignment: .leading, spacing: 4) {
                    Text(university.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 11))
                        Text(university.location)
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white.opacity(0.92))
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: NavigatorTheme.Metrics.imageRadius,
                topTrailingRadius: NavigatorTheme.Metrics.imageRadius
            )
        )
    }

    @ViewBuilder
    private var logoView: some View {
        Group {
            if university.logoImage != nil || university.remoteLogoURL != nil {
                UniversityMediaImage(
                    bundledFilename: university.logoImage,
                    remoteURL: university.remoteLogoURL,
                    contentMode: .fit
                )
            } else {
                Image(systemName: "building.columns.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
        }
        .frame(width: 44, height: 44)
        .background(NavigatorTheme.cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            NavigatorDualMetrics(
                leftTitle: admissionLabel,
                leftValue: university.admissionPercent,
                rightTitle: NavigatorCopy.popularity,
                rightValue: university.popularityPercent
            )

            HStack {
                Text(NavigatorCopy.viewDetails)
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(DS.ColorToken.primaryBlue)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
