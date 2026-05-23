import SwiftUI

/// Главная: часть секций подтягивает `GET /api/v1/*` через `MainDashboardStore`.
struct HomeView: View {
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @EnvironmentObject private var consultantStore: ConsultantStore
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            homeScroll
                .navigationDestination(for: CatalogNavRoute.self) { route in
                    switch route {
                    case .detail(let university):
                        UniversityDetailView(
                            university: university,
                            onBack: { if !path.isEmpty { path.removeLast() } }
                        ) {
                            path.append(CatalogNavRoute.roadmap(university))
                        }
                        .suppressesMainBottomBar()
                    case .roadmap(let university):
                        UniversityRoadmapView(university: university) {
                            if !path.isEmpty { path.removeLast() }
                        }
                        .suppressesMainBottomBar()
                    }
                }
        }
    }

    private var homeScroll: some View {
        ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                HomeHeaderSection(
                    greetingGivenName: mainDashboard.displayGreetingName(),
                    avatarUrl: mainDashboard.profile?.avatarUrl,
                    userId: mainDashboard.profile?.id,
                    unreadNotifications: mainDashboard.unreadNotificationsCount
                )
                SuccessAdmissionsSection(stories: mainDashboard.alumniStories)

                if mainDashboard.isLoading, mainDashboard.profile == nil {
                    APIStateViews.sectionLoading("Обновляем главную…")
                } else if mainDashboard.isRefreshing {
                    APIStateViews.sectionLoading("Обновляем данные…")
                }

                if let err = mainDashboard.lastErrorMessage, !err.isEmpty {
                    APIStateViews.error(err) {
                        Task { await mainDashboard.refreshIfPossible(auth: auth) }
                    }
                }
                AdmissionProgressCard(
                    progress: mainDashboard.admissionProgress,
                    isLoading: mainDashboard.isLoading && mainDashboard.admissionProgress == nil,
                    isEmptyAfterLoad: mainDashboard.hasCompletedInitialLoad && mainDashboard.admissionProgress == nil
                )
                QuickActionsRow(consultant: consultantStore.consultant)
                RecommendedUniversitiesSection(
                    catalogItems: HomeView.recommendedUniversities(from: mainDashboard.universities)
                )
                LatestReviewSection(
                    consultant: consultantStore.consultant,
                    usesLiveConductor: consultantStore.isFromAPI,
                    messagePreview: mainDashboard.lastConductorMessage,
                    relativeTime: mainDashboard.relativeTimeSinceLastConductorMessage()
                )
                FAQSection(serverItems: mainDashboard.faqItems)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .mainTabBottomPadding()
            }
            .scrollIndicators(.hidden)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DS.ColorToken.surface)
            .refreshable {
                async let dashboard: Void = mainDashboard.refreshIfPossible(auth: auth)
                async let consultant: Void = consultantStore.load(auth: auth)
                _ = await (dashboard, consultant)
            }
    }

    /// API жоқ/қате болса — `Resources/Universities` каталогы.
    static func recommendedUniversities(from apiItems: [MainUniversityItem]) -> [UniversityCatalogItem] {
        let merged = UniversityCatalogMerger.build(apiItems: apiItems)
        if merged.isEmpty {
            return Array(UniversityNavigatorData.catalog.prefix(6))
        }
        return Array(merged.prefix(6))
    }
}

// MARK: - Header

private struct HomeHeaderSection: View {
    /// Имя из `GET /api/v1/users/me` (`MainDashboardStore`), иначе общий привет.
    let greetingGivenName: String?
    let avatarUrl: String?
    let userId: String?
    var unreadNotifications: Int = 0

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            NavigationLink {
                ProfilePersonalInfoView()
            } label: {
                ProfileAvatarView(avatarUrl: avatarUrl, userId: userId, size: 52)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 6) {
                Text("С ВОЗВРАЩЕНИЕМ")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                if let name = greetingGivenName, !name.isEmpty {
                    Text("Привет, \(name)! 👋")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                } else {
                    Text("Привет! 👋")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                }
            }

            Spacer()

            NavigationLink {
                NotificationsView()
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textPrimary.opacity(0.75))
                        .frame(width: 44, height: 44)
                        .background(DS.ColorToken.fieldBG)
                        .clipShape(Circle())
                    if unreadNotifications > 0 {
                        Text(unreadNotifications > 99 ? "99+" : "\(unreadNotifications)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.red)
                            .clipShape(Capsule())
                            .offset(x: 4, y: -4)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 4)
    }
}

// MARK: - Admission progress

private struct AdmissionProgressCard: View {
    let progress: AdmissionProgressSnapshot?
    var isLoading: Bool = false
    var isEmptyAfterLoad: Bool = false

    var body: some View {
        Group {
            if isLoading {
                loadingPlaceholder
            } else if let progress {
                progressContent(progress)
            } else if isEmptyAfterLoad {
                emptyPlaceholder
            } else {
                loadingPlaceholder
            }
        }
        .padding(18)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
        )
        .shadow(color: Color.primary.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    private var loadingPlaceholder: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(DS.ColorToken.progressTrack)
                        .frame(width: 180, height: 18)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(DS.ColorToken.progressTrack)
                        .frame(width: 100, height: 14)
                }
                Spacer()
            }
            HStack(spacing: 18) {
                Circle()
                    .stroke(DS.ColorToken.progressTrack, lineWidth: 7)
                    .frame(width: 76, height: 76)
                    .overlay { ProgressView() }
                VStack(alignment: .leading, spacing: 12) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(DS.ColorToken.progressTrack)
                        .frame(height: 14)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(DS.ColorToken.progressTrack)
                        .frame(height: 14)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .redacted(reason: .placeholder)
    }

    private var emptyPlaceholder: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Прогресс поступления")
                .font(.system(size: 18, weight: .medium))
            Text("Войдите снова или обновите главную, чтобы загрузить прогресс.")
                .font(.system(size: 14))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func progressContent(_ progress: AdmissionProgressSnapshot) -> some View {
        let percent = Double(progress.percent) / 100.0
        return VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Прогресс поступления")
                        .font(.system(size: 18, weight: .medium))
                    Text(progress.semesterLabel)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
                Spacer()
                Text("Шаг \(progress.stepCurrent) из \(progress.stepTotal)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(DS.ColorToken.primaryBlue.opacity(0.12))
                    .clipShape(Capsule())
            }

            HStack(alignment: .center, spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(DS.ColorToken.progressTrack, lineWidth: 7)
                    Circle()
                        .trim(from: 0, to: percent)
                        .stroke(DS.ColorToken.primaryBlue, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(progress.percent)%")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                }
                .frame(width: 76, height: 76)

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(progress.checklist.enumerated()), id: \.offset) { _, item in
                        checklistRow(
                            icon: item.isDone ? "checkmark.circle.fill" : "smallcircle.filled.circle",
                            iconColor: item.isDone ? Color.green.opacity(0.85) : DS.ColorToken.primaryBlue,
                            title: item.title
                        )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func checklistRow(icon: String, iconColor: Color, title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(iconColor)
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DS.ColorToken.textPrimary)
        }
    }
}

// MARK: - Quick actions

private struct QuickActionsRow: View {
    let consultant: Consultant

    var body: some View {
        HStack(spacing: 0) {
            NavigationLink {
                ProfileDocumentStorageView()
            } label: {
                quickActionLabel(icon: "doc.badge.plus", title: "Загрузить")
            }
            .buttonStyle(.plain)

            NavigationLink {
                UniversityCatalogScreen(opensRoadmapOnSelect: true)
            } label: {
                quickActionLabel(icon: "graduationcap", title: "ВУЗы")
            }
            .buttonStyle(.plain)

            NavigationLink {
                ConsultantProfileView(consultant: consultant)
            } label: {
                quickActionLabel(icon: "headphones", title: "Консультант")
            }
            .buttonStyle(.plain)

            NavigationLink {
                CreateCalendarTaskView(date: .now)
            } label: {
                quickActionLabel(icon: "checklist", title: "Задачи")
            }
            .buttonStyle(.plain)
        }
    }

    private func quickActionLabel(icon: String, title: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(DS.ColorToken.primaryBlue)
                .frame(height: 28)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(DS.ColorToken.textPrimary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Recommended

private struct RecommendedUniversitiesSection: View {
    let catalogItems: [UniversityCatalogItem]

    private static let palette: [[Color]] = [
        [Color(red: 0.55, green: 0.35, blue: 0.95), DS.ColorToken.primaryBlue],
        [Color(red: 0.85, green: 0.35, blue: 0.35), Color(red: 0.45, green: 0.25, blue: 0.65)],
        [Color(red: 0.2, green: 0.55, blue: 0.45), Color(red: 0.15, green: 0.35, blue: 0.75)],
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Рекомендовано")
                    .font(.system(size: 18, weight: .medium))
                Spacer()
                NavigationLink {
                    UniversityCatalogScreen(opensRoadmapOnSelect: true)
                } label: {
                    Text("Все")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(Array(catalogItems.enumerated()), id: \.element.id) { idx, item in
                        NavigationLink(value: CatalogNavRoute.detail(item)) {
                            UniversityCard(
                                title: item.name,
                                subtitle: item.location,
                                match: "\(item.admissionPercent)% поступление",
                                heroImage: item.heroImage,
                                fallbackColors: Self.palette[idx % Self.palette.count]
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.trailing, 4)
            }
        }
    }
}

private struct UniversityCard: View {
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let subtitle: String
    let match: String
    var heroImage: String = ""
    var fallbackColors: [Color] = [DS.ColorToken.primaryBlue, DS.ColorToken.primaryBlueDark]

    private var hasBundledHero: Bool {
        !heroImage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && UniversityBundleImage.uiImage(named: heroImage) != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if hasBundledHero {
                        UniversityMediaImage(bundledFilename: heroImage)
                            .frame(height: 140)
                            .frame(maxWidth: .infinity)
                            .clipped()
                    } else {
                        LinearGradient(colors: fallbackColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                            .frame(height: 140)
                            .overlay {
                                Image(systemName: "building.columns.fill")
                                    .font(.system(size: 44))
                                    .foregroundStyle(.white.opacity(0.35))
                            }
                    }
                }
                .overlay {
                    LinearGradient(
                        colors: [.clear, Color.black.opacity(0.35)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                }
                .overlay(alignment: .topTrailing) {
                    Text(match)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.black.opacity(0.28))
                        .clipShape(Capsule())
                        .padding(10)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 17, weight: .medium))
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                Text("Подробнее")
                    .font(.system(size: 15, weight: .medium))
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .foregroundStyle(.white)
                    .background(DS.ColorToken.primaryBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.top, 4)
            }
            .padding(14)
            .background(DS.ColorToken.cardBackground)
        }
        .frame(width: 280)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: DS.cardShadowColor(for: colorScheme), radius: 14, x: 0, y: 6)
    }
}

// MARK: - Review

private struct LatestReviewSection: View {
    let consultant: Consultant
    var usesLiveConductor: Bool = true
    let messagePreview: String?
    let relativeTime: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Последний отзыв")
                .font(.system(size: 18, weight: .medium))

            NavigationLink {
                ConsultantProfileView(consultant: consultant)
            } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        ConsultantPortrait(consultant: consultant, contentMode: .fill)
                            .frame(width: 44, height: 44)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(consultant.name)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(DS.ColorToken.textPrimary)
                            if !usesLiveConductor {
                                Text("Профиль консультанта загружается с сервера")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(DS.ColorToken.textSecondary)
                            }
                            Text(relativeTime ?? "Недавно")
                                .font(.system(size: 12))
                                .foregroundStyle(DS.ColorToken.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.6))
                    }

                    Text(messagePreview ?? "Ваше мотивационное письмо выглядит убедительно. Обратите больше внимания на цели исследования во втором абзаце...")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textPrimary.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                        .lineLimit(4)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(DS.ColorToken.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
                )
                .shadow(color: Color.primary.opacity(0.06), radius: 12, x: 0, y: 4)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - FAQ

private struct FAQSection: View {
    /// `GET /api/v1/faqs`
    let serverItems: [MainFAQItem]

    private let cardSpacing: CGFloat = 12

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Часто задаваемые вопросы")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(DS.ColorToken.textPrimary)

            if serverItems.isEmpty {
                APIStateViews.empty(
                    title: "Вопросы пока пусты",
                    subtitle: "Вопросы появятся после загрузки с сервера."
                )
            } else {
                VStack(spacing: cardSpacing) {
                    ForEach(serverItems) { item in
                        faqCard(title: item.question, answer: item.answer)
                    }
                }
            }
        }
    }

    private func faqCard(title: String, answer: String) -> some View {
        DisclosureGroup {
            Text(answer)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 6)
        } label: {
            Text(title)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(DS.ColorToken.textPrimary)
                .multilineTextAlignment(.leading)
        }
        .tint(DS.ColorToken.textSecondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
                    .padding(.horizontal, 12)
                    .frame(height: 10)
                    .blur(radius: 5)
                    .offset(y: 5)

                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(DS.ColorToken.cardBackground)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
        )
        .padding(.bottom, 6)
    }
}

#Preview {
    HomeView()
        .environmentObject(MainDashboardStore())
        .environmentObject(ConsultantStore())
}
