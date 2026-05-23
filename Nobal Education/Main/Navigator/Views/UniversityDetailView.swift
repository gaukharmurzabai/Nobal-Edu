import SwiftUI

/// Детальная карточка вуза — единый макет KBTU для всех вузов.
struct UniversityDetailView: View {
    let university: UniversityCatalogItem
    var onBack: (() -> Void)? = nil
    var onSelect: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthStore

    @State private var enrichedAbout: String?
    @State private var apiPrograms: [UniversityProgramOut] = []
    @State private var isLoadingDetail = false

    private let api = UniversitiesAPI()
    private var contentInset: CGFloat { NavigatorTheme.Metrics.detailContentHorizontalPadding }

    private var extras: UniversityDetailExtras {
        UniversityNavigatorData.idealDetailExtras(for: university, apiPrograms: apiPrograms)
    }

    private var displayPrograms: [String] {
        let fromAPI = apiPrograms.map(\.displayTitle)
        if !fromAPI.isEmpty { return fromAPI }
        if !extras.programs.isEmpty { return extras.programs }
        return ["Бакалавриат", "Магистратура", "Докторантура (PhD)"]
    }

    private var shareText: String {
        var lines = [university.name, university.location, "", aboutText]
        if !displayPrograms.isEmpty {
            lines.append("")
            lines.append("Программы:")
            lines.append(contentsOf: displayPrograms.prefix(6))
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        GeometryReader { geo in
            let topInset = geo.safeAreaInsets.top
            let bottomInset = geo.safeAreaInsets.bottom

            ScrollView {
                VStack(spacing: 0) {
                    heroSection(topInset: topInset)

                    sheetContent()
                        .offset(y: -NavigatorTheme.Metrics.detailSheetOverlap)
                }
                .frame(width: geo.size.width)
            }
            .contentMargins(.horizontal, 0, for: .scrollContent)
            .contentMargins(.bottom, bottomInset, for: .scrollContent)
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
            .background(UniversityDetailStyle.pageBackground.ignoresSafeArea())
            .overlay(alignment: .top) {
                heroTopBar(topInset: topInset)
            }
        }
        .navigationBarHidden(true)
        .suppressesMainBottomBar()
        .task { await loadDetail() }
    }

    // MARK: - Hero

    private func heroSection(topInset: CGFloat) -> some View {
        ZStack {
            UniversityMediaImage(
                bundledFilename: university.heroImage,
                remoteURL: university.remoteHeroURL
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if university.heroImage.isEmpty,
               university.remoteHeroURL?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false {
                LinearGradient(
                    colors: [
                        DS.ColorToken.primaryBlue.opacity(0.55),
                        DS.ColorToken.primaryBlue.opacity(0.85),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .frame(height: NavigatorTheme.Metrics.detailHeroHeight + topInset)
        .frame(maxWidth: .infinity)
        .clipped()
        .overlay(alignment: .bottom) {
            LinearGradient(
                colors: [.clear, Color.black.opacity(0.2)],
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(height: 80)
            .allowsHitTesting(false)
        }
        .padding(.top, -topInset)
        .frame(height: NavigatorTheme.Metrics.detailHeroHeight)
    }

    private func heroTopBar(topInset: CGFloat) -> some View {
        let buttonSize = NavigatorTheme.Metrics.detailHeroBarButtonSize
        let horizontalInset = NavigatorTheme.Metrics.detailHeroBarHorizontalPadding
        let barTopY = topInset + NavigatorTheme.Metrics.detailHeroBarTopPadding

        return HStack(spacing: 0) {
            NavigatorHeroIconButton(icon: "chevron.left", style: .frostedLightIcon, action: popDetail)
            Spacer(minLength: 0)
            ShareLink(item: shareText, subject: Text(university.name), message: Text(shareText)) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: buttonSize, height: buttonSize)
                    .background { HeroGlassCircleBackground(photoOverlay: true) }
                    .shadow(color: .black.opacity(0.14), radius: 8, y: 2)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .padding(.horizontal, horizontalInset)
        .padding(.top, barTopY)
    }

    // MARK: - White sheet (весь контент + кнопка в одном блоке, как в макете)

    private func sheetContent() -> some View {
        VStack(alignment: .leading, spacing: NavigatorTheme.Metrics.detailSectionSpacing) {
            identityRow

            VStack(spacing: NavigatorTheme.Metrics.detailBlockSpacing) {
                detailStatBox(
                    title: NavigatorCopy.admissionSuccess,
                    value: normalizedPercent(university.admissionPercent),
                    color: DS.ColorToken.primaryBlue
                )

                detailStatBox(
                    title: NavigatorCopy.popularity,
                    value: normalizedPercent(university.popularityPercent),
                    color: UniversityDetailStyle.popularityGreen
                )
            }

            detailSection(title: NavigatorCopy.aboutUniversity) {
                if isLoadingDetail, enrichedAbout == nil {
                    ProgressView()
                }
                Text(aboutText)
                    .font(.system(size: 15))
                    .foregroundStyle(UniversityDetailStyle.bodyText)
                    .lineSpacing(4)
                    .multilineTextAlignment(.leading)
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            detailSection(title: NavigatorCopy.programs) {
                programsRow
            }

            detailSection(title: extras.studentLifeTitle) {
                studentLifeScroll
            }

            detailSection(title: NavigatorCopy.faculties) {
                facultiesList
            }

            detailSection(title: NavigatorCopy.additional) {
                additionalList
            }

            Button(action: onSelect) {
                Text(NavigatorCopy.selectUniversity)
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(.horizontal, contentInset)
        .padding(.top, NavigatorTheme.Metrics.detailSheetTopPadding)
        .padding(.bottom, NavigatorTheme.Metrics.detailSheetBottomPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(UniversityDetailStyle.sheetBackground)
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: NavigatorTheme.Metrics.sheetTopRadius,
                topTrailingRadius: NavigatorTheme.Metrics.sheetTopRadius
            )
        )
        .shadow(color: DS.cardShadowColor(for: colorScheme), radius: 12, y: -4)
    }

    private func detailSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: NavigatorTheme.Metrics.detailBlockSpacing) {
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(UniversityDetailStyle.titleText)
            content()
        }
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
    }

    private func detailStatBox(title: String, value: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(UniversityDetailStyle.secondaryText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                Text("\(value)%")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(color)
                    .fixedSize(horizontal: true, vertical: false)
            }
            detailProgressBar(value: value, color: color)
        }
        .padding(14)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .background(UniversityDetailStyle.statCardBackground)
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(UniversityDetailStyle.statCardBorder, lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func detailProgressBar(value: Int, color: Color) -> some View {
        Capsule()
            .fill(DS.ColorToken.progressTrack)
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Capsule()
                        .fill(color)
                        .frame(width: max(0, geo.size.width * CGFloat(min(value, 100)) / 100))
                }
            }
            .frame(height: 5)
            .frame(minWidth: 0, maxWidth: .infinity)
    }

    private var programsRow: some View {
        horizontalContentScroll {
            HStack(spacing: 8) {
                ForEach(displayPrograms, id: \.self) { program in
                    Text(program)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(DS.ColorToken.primaryBlue.opacity(0.1))
                        .clipShape(Capsule())
                }
            }
        }
    }

    private var studentLifeScroll: some View {
        horizontalContentScroll {
            HStack(spacing: NavigatorTheme.Metrics.detailBlockSpacing) {
                ForEach(extras.studentLifeCards) { card in
                    studentLifeCard(card)
                }
            }
        }
    }

    /// Горизонтальный скролл в пределах колонки контента (не выходит за 10 pt padding).
    private func horizontalContentScroll<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            content()
        }
        .frame(minWidth: 0, maxWidth: .infinity)
        .clipped()
    }

    private var facultiesList: some View {
        VStack(spacing: 10) {
            ForEach(extras.faculties) { faculty in
                facultyRow(faculty)
            }
        }
    }

    private var additionalList: some View {
        VStack(spacing: 10) {
            ForEach(extras.additional) { item in
                additionalCard(item)
            }
        }
    }

    private func studentLifeCard(_ card: UniversityStudentLifeCard) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if let image = card.imageName, !image.isEmpty {
                    UniversityMediaImage(bundledFilename: image)
                } else {
                    ZStack {
                        DS.ColorToken.elevatedSurface
                        Image(systemName: "photo")
                            .font(.system(size: 28))
                            .foregroundStyle(UniversityDetailStyle.secondaryText.opacity(0.4))
                    }
                }
            }
            .frame(width: 200, height: 110)
            .clipped()

            VStack(alignment: .leading, spacing: 6) {
                Text(card.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(UniversityDetailStyle.titleText)
                Text(card.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(UniversityDetailStyle.secondaryText)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
        }
        .frame(width: 200, alignment: .leading)
        .background(UniversityDetailStyle.statCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(UniversityDetailStyle.statCardBorder, lineWidth: 1)
        )
    }

    private func facultyRow(_ faculty: UniversityFacultyItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: faculty.icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(faculty.accent.color)
                .frame(width: 40, height: 40)
                .background(faculty.accent.color.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(faculty.name)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(UniversityDetailStyle.titleText)
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 4)

            if let rank = faculty.topRank {
                topPill("ТОП №\(rank)")
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(UniversityDetailStyle.secondaryText.opacity(0.5))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .background(UniversityDetailStyle.statCardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(UniversityDetailStyle.statCardBorder, lineWidth: 1)
        )
    }

    private func additionalCard(_ item: UniversityAdditionalItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.title.uppercased())
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                Spacer(minLength: 8)
                Text(item.value)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(UniversityDetailStyle.titleText)
            }
            Text(item.footnote)
                .font(.system(size: 13))
                .foregroundStyle(UniversityDetailStyle.secondaryText)
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .background(UniversityDetailStyle.additionalCardBackground(for: colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func topPill(_ text: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: "star.fill")
                .font(.system(size: 9))
            Text(text)
                .font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(DS.ColorToken.primaryBlue)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(DS.ColorToken.primaryBlue.opacity(0.1))
        .clipShape(Capsule())
    }

    private var identityRow: some View {
        HStack(alignment: .top, spacing: 12) {
            Group {
                if university.logoImage != nil || university.remoteLogoURL != nil {
                    UniversityMediaImage(
                        bundledFilename: university.logoImage,
                        remoteURL: university.remoteLogoURL,
                        contentMode: .fit
                    )
                } else {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                }
            }
            .frame(width: 56, height: 56)
            .padding(4)
            .background(UniversityDetailStyle.logoPlateBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(UniversityDetailStyle.statCardBorder, lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(university.name)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(UniversityDetailStyle.titleText)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(alignment: .top, spacing: 4) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 12))
                        .padding(.top, 2)
                    Text(university.location)
                        .font(.system(size: 14, weight: .regular))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(UniversityDetailStyle.secondaryText)
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
    }

    private func popDetail() {
        if let onBack { onBack() } else { dismiss() }
    }

    private var aboutText: String {
        let raw = (enrichedAbout ?? university.about).trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty {
            return "Университет с программами бакалавриата, магистратуры и докторантуры. Подробности о поступлении, стипендиях и кампусе — на сайте вуза."
        }
        return raw
    }

    private func normalizedPercent(_ value: Int) -> Int {
        min(100, max(0, value))
    }

    private func loadDetail() async {
        guard let token = auth.tokens?.accessToken else { return }
        isLoadingDetail = true
        defer { isLoadingDetail = false }
        guard let data = try? await api.detail(accessToken: token, universityId: university.id).data else {
            return
        }
        if let desc = data.university.description, !desc.isEmpty {
            enrichedAbout = desc
        }
        if !data.programs.isEmpty {
            apiPrograms = data.programs
        }
    }
}

// MARK: - Adaptive palette (light / dark)

private enum UniversityDetailStyle {
    static let pageBackground = DS.ColorToken.groupedCanvas
    static let sheetBackground = DS.ColorToken.surface
    static let titleText = DS.ColorToken.textPrimary
    static let bodyText = DS.ColorToken.textSecondary
    static let secondaryText = DS.ColorToken.textSecondary
    static let statCardBackground = DS.ColorToken.cardBackground
    static let statCardBorder = DS.ColorToken.cardStroke
    static let popularityGreen = DS.ColorToken.successGreen
    /// Логотипдер көбіне ақ/ашық фонда — екі темада да контраст сақталады.
    static let logoPlateBackground = Color(uiColor: .secondarySystemGroupedBackground)

    static func additionalCardBackground(for scheme: ColorScheme) -> Color {
        DS.ColorToken.primaryBlue.opacity(scheme == .dark ? 0.18 : 0.08)
    }
}
